import AppKit
import AllyClickerCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settingsStore = SettingsStore()
    private var settings = Settings()

    private var panel: PanelViewController!
    /// Fades the panel while a film plays full screen or nobody is at the Mac.
    private let dimmer = AutoDimmer()
    private var controller: DwellController!
    private var runner: DwellRunner!
    private let injector = CGMouseInjector()
    private let permission = AXPermission()
    private var autoScroller: AutoScroller!
    private let sound = SoundPlayer()
    private let clickFeedback = ClickFeedback()
    private var statusBar: StatusBarController!
    private let settingsWindow = SettingsWindowController()

    // Tracks the armed action (and when a DRAG arm was cleared by a swipe), so
    // dwelling ON/OFF with DRAG intent enters panel-move mode instead of toggling.
    private var lastArmed: DwellEngine.Action? = nil
    private var dragArmedClearedAt: Date? = nil

    /// Intent to move the panel: DRAG is armed right now (user moved within the
    /// panel from the DRAG button to ON/OFF, armed never cleared), OR it was just
    /// cleared by a swipe on the way in (overshoot to desktop and back).
    private func dragIntended() -> Bool {
        if lastArmed == .leftDrag { return true }
        if let t = dragArmedClearedAt { return Date().timeIntervalSince(t) < 3.0 }
        return false
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        BackgroundCursor.enable()   // allow cursor changes while never-active
        settings = settingsStore.load()
        LoginItem.claim()   // undo a dev build that took over the login item
        // Before the panel is made; the overlays made already are updated here.
        PanelWindow.setHiddenFromCapture(settings.appearance.hideFromCapture)
        sound.enabled = settings.appearance.audio
        sound.volume = SoundPlayer.level(settings.appearance.audioVolume)
        sound.clickSoundName = settings.appearance.clickSound
        sound.armSoundName   = settings.appearance.armSound
        sound.armVolume      = SoundPlayer.level(settings.appearance.armVolume)
        clickFeedback.enabled = settings.appearance.clickFeedback
        // Request Accessibility if missing: the system adds AllyClicker to the list
        // and shows its own "Open System Settings" dialog. The panel still appears;
        // clicks just won't inject until access is granted.
        requestAccessibilityIfNeeded()
        releaseStrandedButton()
        startDwelling()

        statusBar = StatusBarController(onOpenSettings: { [weak self] in
            guard let self else { return }
            self.settingsWindow.show(settings: self.settings) { [weak self] edited in
                self?.applySettings(edited)
            }
        })
    }

    /// A button left down by a previous run — we crashed, or were killed under a
    /// held drag — is still down now, and nothing else will ever release it. For a
    /// user whose only input is a head tracker that means every movement drags
    /// something, with no way out but a helper.
    ///
    /// The macOS SmartNav does exactly this and no more: `mouseSetup()` calls
    /// `mouseReset()`, which calls `SCRUT_ReleaseAllMouseButtons()`. A physical
    /// button genuinely held at the instant this application launches would be
    /// released too; at launch that is not a real situation, and the failure it
    /// prevents is one the user cannot recover from alone.
    private func releaseStrandedButton() {
        guard CGButtonState().isLeftPressed else { return }
        injector.mouseUp(at: CursorSampler().location)
    }

    func applicationWillTerminate(_ notification: Notification) {
        // Never leave a synthetic button stuck down.
        controller?.releaseHeldButton()
        runner?.stop()
    }

    // MARK: - Wiring

    private func startDwelling() {
        panel = PanelViewController(settings: settings)
        controller = DwellController(
            settings: settings,
            sampler: CursorSampler(),
            mapper: panel,
            injector: injector,
            buttons: CGButtonState(),
            permission: permission
        )

        rebuildAutoScroller()

        controller.willFire = { [weak self] action, point in
            guard let self, action == .middle else { return false }
            // Over a link → plain middle click (open in new tab). Otherwise scroll.
            if ElementInspector.isLink(at: point) {
                self.injector.click(.middle, at: point)
                self.sound.playClick()
                self.clickFeedback.flash(at: point)
            } else {
                self.enterAutoScroll(at: point)
            }
            return true   // handled either way — no default injection
        }

        controller.onFired = { [weak self] _, point in
            self?.sound.playClick()
            self?.clickFeedback.flash(at: point)
        }

        controller.onUIEffect = { [weak self] effect in
            guard let self else { return }
            if case .setArmed(let action) = effect {
                let changed = action != self.lastArmed
                // DRAG armed → cleared (cursor entered panel) = intent to move.
                if action == nil, self.lastArmed == .leftDrag {
                    self.dragArmedClearedAt = Date()
                }
                self.lastArmed = action
                self.panel.setArmed(action)
                // Only chirp on a real change — the engine re-emits setArmed(same)
                // every dwell cycle while the cursor sits on a panel button.
                if changed, action != nil { self.sound.playArm() }
            }
            // dwellProgress / clearProgress intentionally ignored (spec §2).
        }

        controller.onZone = { [weak self] zone in self?.updateCursor(zone: zone) }

        controller.onCommand = { [weak self] command in
            guard let self else { return }
            switch command {
            case .togglePanel:
                // If DRAG is the current intent, move the panel instead of toggling.
                if self.dragIntended() {
                    self.dragArmedClearedAt = nil
                    self.enterMoveMode()
                } else {
                    self.panel.showCommand(command)
                    self.panel.toggleCollapsed()
                }
            case .launchKeyboard:
                // Deferred: KEYBOARD action is on hold. Button stays on the panel
                // but does nothing for now (KeyboardLauncher kept for later).
                self.panel.showCommand(command)
            }
        }

        panel.armedProvider = { [weak controller] in controller?.armed }
        panel.onPositionChanged = { [weak self] x, y in
            guard let self else { return }
            self.settings.panel.positionX = x
            self.settings.panel.positionY = y
            self.settingsStore.save(self.settings)
        }
        panel.onMoveEnded = { [weak self] in
            self?.controller.armDefaultIfEnabled()   // Left resumes as the resting state
        }
        panel.setArmed(controller.armed)
        panel.show()
        if settings.panel.launchCollapsed { panel.startCollapsed() }

        runner = DwellRunner(controller: controller, intervalMs: settings.stillness.trackerIntervalMs)
        // The one place that decides whether dwelling runs, and it decides by
        // looking rather than by remembering. Both modes own the cursor while
        // they last; neither has to remember to give it back.
        runner.isSuspended = { [weak self] in
            guard let self else { return true }
            return self.autoScroller?.isActive == true || self.panel.isMoving
        }
        runner.start()

        dimmer.onChange = { [weak self] dimmed in
            guard let self else { return }
            self.panel.setDim(dimmed ? AutoDimmer.fadedAlpha : 1, duration: AutoDimmer.transition)
            // Fading also lets go of the armed action, for a film and for an
            // idle Mac alike, asked for on 2026-12-13: a pointer resting on the
            // film, or wherever it was left, must not click it. A drag in
            // progress lets go of its button first, so none is left down.
            if dimmed {
                self.controller.releaseHeldButton()
                // Before clearing: a scroll that ends re-arms Left.
                self.autoScroller?.stop()
                self.controller.clearArmed()
                self.dragArmedClearedAt = nil   // not the start of a panel move
            }
        }
        // Last, once the controller exists: a film already playing fades the
        // panel, and clears the armed action, at once.
        dimmer.idleDelay = TimeInterval(settings.appearance.idleFadeSeconds)
        dimmer.fadesDuringVideo = settings.appearance.fadeDuringVideo
        dimmer.fadesWhenIdle = settings.appearance.fadeWhenIdle
    }

    /// (Re)build the auto-scroller from current settings (captures config + dwell).
    private func rebuildAutoScroller() {
        autoScroller?.stop()   // never orphan a running scroll timer / stranded anchor
        autoScroller = AutoScroller(
            config: settings.autoScroll,
            stillRadius: Double(settings.autoScroll.stillRadiusPx),
            dwellSeconds: settings.effectiveDwellMouseSeconds,
            injector: injector)
        autoScroller.shouldExit = { [weak self] cursor in
            guard let self else { return true }
            if case .desktop = self.panel.zone(at: cursor) { return false }
            return true
        }
        autoScroller.onExit = { [weak self] in
            self?.controller.armDefaultIfEnabled()   // Left resumes after MIDDLE's one-shot
        }
    }

    // MARK: - Apply settings (from the Settings window)

    /// Persist edited settings and apply them to the running app live. Covers the
    /// engine-side params (timing/sensitivity/clicks/scroll) and the panel layout
    /// (button set/width/transparency) — the latter rebuilt in place, no restart.
    private func applySettings(_ edited: Settings) {
        var edited = edited
        // The settings window holds a snapshot taken when it opened; if the user
        // dragged the panel meanwhile, that snapshot's position is stale. Keep the
        // live position so saving never yanks the panel back to where it was.
        edited.panel.positionX = settings.panel.positionX
        edited.panel.positionY = settings.panel.positionY

        // Changing orientation invalidates the old placement (a right-edge column
        // makes no sense as a row): drop the saved position so the panel re-docks to
        // the new orientation's default (horizontal → top-center).
        if settings.panel.orientation != edited.panel.orientation {
            edited.panel.positionX = nil
            edited.panel.positionY = Settings.Panel().positionY
        }

        let panelChanged = settings.panel.items != edited.panel.items
            || settings.panel.width != edited.panel.width
            || settings.panel.orientation != edited.panel.orientation
            || settings.appearance.transparency != edited.appearance.transparency
            || settings.appearance.iconStyle != edited.appearance.iconStyle
            || settings.appearance.iconScale != edited.appearance.iconScale

        settings = edited
        settingsStore.save(edited)
        sound.enabled = edited.appearance.audio
        sound.volume = SoundPlayer.level(edited.appearance.audioVolume)
        sound.clickSoundName = edited.appearance.clickSound
        sound.armSoundName   = edited.appearance.armSound
        sound.armVolume      = SoundPlayer.level(edited.appearance.armVolume)
        clickFeedback.enabled = edited.appearance.clickFeedback
        PanelWindow.setHiddenFromCapture(edited.appearance.hideFromCapture)
        dimmer.idleDelay = TimeInterval(edited.appearance.idleFadeSeconds)
        dimmer.fadesDuringVideo = edited.appearance.fadeDuringVideo
        dimmer.fadesWhenIdle = edited.appearance.fadeWhenIdle
        controller.updateSettings(edited)   // engine reads these each tick
        rebuildAutoScroller()               // captures config/dwell at build time

        if panelChanged {
            panel.rebuild(with: edited)
            panel.setArmed(controller.armed)   // re-sync the pill to real armed state
        }
    }

    // MARK: - Cursor

    private var appliedPanelCursor = false

    private func updateCursor(zone: DwellEngine.Zone) {
        if panel.isMoving { return }   // the move loop owns the cursor
        if let c = CursorPolicy.cursor(zone: zone, dragIntent: dragIntended()) {
            c.set()
            appliedPanelCursor = true
        } else if appliedPanelCursor {
            // Reset once when leaving the panel to the desktop (don't clobber other
            // apps' cursors every tick).
            NSCursor.arrow.set()
            appliedPanelCursor = false
        }
    }

    /// Enter auto-scroll from the given anchor point. Dwelling stops for as long
    /// as the scroller is active — not because anything switched it off, but
    /// because `runner.isSuspended` asks the scroller every tick.
    private func enterAutoScroll(at point: Point) {
        controller.clearArmed()   // MIDDLE consumed
        lastArmed = nil
        autoScroller.start(at: point)
    }

    /// Let the panel follow the cursor until dropped. Dwelling stops for as long
    /// as the panel is moving, by the same question.
    private func enterMoveMode() {
        controller.clearArmed()  // clear engine armed (also clears pill via onUIEffect)
        lastArmed = nil
        dragArmedClearedAt = nil
        panel.beginMove()
    }

    // MARK: - Accessibility permission

    /// prompt:true — if not yet trusted, macOS adds this signed binary to the
    /// Accessibility list and shows its own "Open System Settings" dialog.
    @discardableResult
    private func requestAccessibilityIfNeeded() -> Bool {
        let prompt = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        return AXIsProcessTrustedWithOptions([prompt: true] as CFDictionary)
    }
}
