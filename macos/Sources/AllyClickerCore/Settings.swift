import Foundation

// MARK: - Settings
//
// Behavioral settings model. Defaults are the user's real tuned values extracted
// from Point-N-Click 3.0.3.2 Windows registry (HKCU:\Software\Point-N-Click).
//
// Timing values stored as milliseconds (Int). Use `…Seconds` computed properties
// when driving timers.
//
// DECODING IS RESILIENT TO MISSING KEYS: every struct implements init(from:) with
// decodeIfPresent, falling back to its default value. This means a settings.json
// written by an older build (missing fields added later) still loads, preserving
// the user's tuned values instead of silently resetting everything to defaults.

public struct Settings: Codable, Equatable {
    public var timing = Timing()
    public var stillness = Stillness()
    public var clicks = Clicks()
    public var autoScroll = AutoScroll()
    public var appearance = Appearance()
    public var panel = Panel()
    public var commands = Commands()
    public var calibration = Calibration()

    public init() {}

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = Settings()
        timing      = try c.decodeIfPresent(Timing.self,      forKey: .timing)      ?? d.timing
        stillness   = try c.decodeIfPresent(Stillness.self,   forKey: .stillness)   ?? d.stillness
        clicks      = try c.decodeIfPresent(Clicks.self,      forKey: .clicks)      ?? d.clicks
        autoScroll  = try c.decodeIfPresent(AutoScroll.self,  forKey: .autoScroll)  ?? d.autoScroll
        appearance  = try c.decodeIfPresent(Appearance.self,  forKey: .appearance)  ?? d.appearance
        panel       = try c.decodeIfPresent(Panel.self,       forKey: .panel)       ?? d.panel
        commands    = try c.decodeIfPresent(Commands.self,    forKey: .commands)    ?? d.commands
        calibration = try c.decodeIfPresent(Calibration.self, forKey: .calibration) ?? d.calibration
        // The scroll's stop tolerance used to be the click's Jitter tolerance.
        // Settings saved before it had a key of its own keep scrolling as they did;
        // with no scroll section at all there is nothing to keep, and defaults stand.
        if let probe = try c.decodeIfPresent(ScrollStillRadiusProbe.self, forKey: .autoScroll),
           probe.stillRadiusPx == nil {
            autoScroll.stillRadiusPx = AutoScroll.clampStillRadius(stillness.sensitivity)
        }
    }

    /// Reads only whether `autoScroll.stillRadiusPx` was saved at all.
    private struct ScrollStillRadiusProbe: Decodable {
        var stillRadiusPx: Int?
    }

    /// Effective desktop auto-click dwell time (seconds).
    /// If calibration is enabled and valid, use the PNC-style adaptive formula;
    /// otherwise fall back to the manual `timing.dwellTimeMouseMs`.
    public var effectiveDwellMouseSeconds: TimeInterval {
        if let ms = calibration.computedDwellMs(sensitivity: stillness.sensitivity) {
            return Double(ms) / 1000
        }
        return timing.dwellTimeMouseSeconds
    }
}

// MARK: - Timing

extension Settings {
    public struct Timing: Codable, Equatable {
        /// How long to dwell on a panel button before it is selected (ms).
        public var dwellTimeMs: Int = 320
        /// How long the cursor must stay still before an auto-click fires (ms).
        public var dwellTimeMouseMs: Int = 195

        /// DRAG phase 1: how long to dwell at the start point before mouseDown (ms).
        public var autoSelectDownMs: Int = 320
        /// DRAG phase 2: how long to dwell at the end point before mouseUp (ms).
        public var autoSelectUpMs: Int = 210
        /// Quiet time after a takeover mode (auto-scroll, panel move) hands control
        /// back, during which no dwell can fire. Without it the re-armed Left goes
        /// off one AutoMouse Delay after you stop — around 200 ms, far too fast to
        /// call off, so ending a scroll kept opening whatever was underneath.
        public var modeExitGraceMs: Int = 500

        public var dwellTimeSeconds: TimeInterval { Double(dwellTimeMs) / 1000 }
        public var dwellTimeMouseSeconds: TimeInterval { Double(dwellTimeMouseMs) / 1000 }
        public var autoSelectDownSeconds: TimeInterval { Double(autoSelectDownMs) / 1000 }
        public var autoSelectUpSeconds: TimeInterval { Double(autoSelectUpMs) / 1000 }
        public var modeExitGraceSeconds: TimeInterval { Double(modeExitGraceMs) / 1000 }

        public init() {}

        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            let d = Timing()
            dwellTimeMs      = try c.decodeIfPresent(Int.self, forKey: .dwellTimeMs)      ?? d.dwellTimeMs
            dwellTimeMouseMs = try c.decodeIfPresent(Int.self, forKey: .dwellTimeMouseMs) ?? d.dwellTimeMouseMs
            autoSelectDownMs = try c.decodeIfPresent(Int.self, forKey: .autoSelectDownMs) ?? d.autoSelectDownMs
            autoSelectUpMs   = try c.decodeIfPresent(Int.self, forKey: .autoSelectUpMs)   ?? d.autoSelectUpMs
            modeExitGraceMs  = try c.decodeIfPresent(Int.self, forKey: .modeExitGraceMs)  ?? d.modeExitGraceMs
        }
    }
}

// MARK: - Stillness detection

extension Settings {
    public struct Stillness: Codable, Equatable {
        /// Movement tolerance in points. 1 = tightest. Higher = more jitter-tolerant.
        /// Crucial for head trackers: the head always trembles slightly.
        public var sensitivity: Int = 1
        /// Cursor sampling interval (ms). 5ms = 200 Hz — matches PNC.
        public var trackerIntervalMs: Int = 5
        /// Minimum cursor movement (points) that counts as "moved to a new target".
        /// Used in two places:
        ///  • after a fire, the cursor must move this far before anything fires
        ///    again (so a parked cursor does not machine-gun clicks);
        ///  • after a drag's mouseDown, the cursor must move this far before the
        ///    mouseUp phase can begin (prevents a zero-length drag).
        public var moveRadiusPx: Int = 10

        public init() {}

        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            let d = Stillness()
            sensitivity       = try c.decodeIfPresent(Int.self, forKey: .sensitivity)       ?? d.sensitivity
            trackerIntervalMs = try c.decodeIfPresent(Int.self, forKey: .trackerIntervalMs) ?? d.trackerIntervalMs
            moveRadiusPx      = try c.decodeIfPresent(Int.self, forKey: .moveRadiusPx)      ?? d.moveRadiusPx
        }
    }
}

// MARK: - Click configuration

extension Settings {
    /// Click *behavior* only. Which buttons appear on the panel is configured by
    /// `panel.items`, not here.
    public struct Clicks: Codable, Equatable {
        /// After any action fires, revert armed action to left click.
        public var defaultLeft: Bool = true
        /// Cancel the armed action after one execution (vs. repeat forever).
        public var autoCancel: Bool = true
        /// Auto-disarm after this many seconds of NO cursor movement. 0 = never.
        /// DEFAULT OFF: the armed action must persist until the user swipes it away or
        /// picks another one. A silent timeout contradicts that model and reads as the
        /// app "switching itself off" (e.g. while reading a page without moving), which
        /// confused more than it protected. Still available for anyone who wants it.
        public var idleDisarmSeconds: Int = 0

        public init() {}

        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            let d = Clicks()
            defaultLeft       = try c.decodeIfPresent(Bool.self, forKey: .defaultLeft) ?? d.defaultLeft
            autoCancel        = try c.decodeIfPresent(Bool.self, forKey: .autoCancel)  ?? d.autoCancel
            idleDisarmSeconds = try c.decodeIfPresent(Int.self, forKey: .idleDisarmSeconds) ?? d.idleDisarmSeconds
        }
    }
}

// MARK: - Auto-scroll

extension Settings {
    /// Tunable parameters for the middle-click auto-scroll mode.
    /// Algorithm ported from LinearMouse (MIT). Constants are tunable; the
    /// real-world feel must be validated on a Mac.
    public struct AutoScroll: Codable, Equatable {
        /// Movement within this radius (px) of the anchor produces no scroll.
        public var deadZonePx: Double = 10
        /// Constant scroll speed added once outside the dead zone (px/tick).
        public var base: Double = 0
        /// Multiplier on sqrt(distance beyond dead zone) — controls ramp-up.
        public var boost: Double = 3
        /// How steeply speed grows with distance from the anchor: the power the
        /// distance is raised to. 0.5 is the plain square root (the original ramp);
        /// higher keeps the start near the anchor slow and makes far out much faster,
        /// so a long page can be crossed without moving the head far.
        public var accelerationExponent: Double = 0.5
        /// Maximum scroll delta per tick (px), to cap runaway speed.
        public var maxSpeedPerTick: Double = 160
        /// User-facing speed multiplier applied to the final scroll delta.
        /// <1 slower (for less precise users), >1 faster. 0.5 is a comfortable default.
        public var intensity: Double = 0.5
        /// Whether ending auto-scroll also left-clicks where the cursor stopped.
        /// Off: you hold the cursor still in order to *stop scrolling*, and on a page
        /// full of links that click opens whatever happens to be underneath — landing
        /// in a task instead of stopping on the board you were reading.
        public var clickOnExit: Bool = false
        /// Extra stillness, on top of the AutoMouse Delay, before auto-scroll ends.
        /// 0 keeps the exit as quick as a click. Reading, you can stop for a moment
        /// without meaning to stop scrolling, and 0.2 s is shorter than that moment.
        public var exitDelayMs: Int = 0
        /// How far the cursor may move between two frames (pt, ~16 ms apart) and
        /// still count as stopped, for ending auto-scroll. Its own setting, apart
        /// from the click's Jitter tolerance: measured frame to frame it is a speed —
        /// 5 pt a frame is ~300 pt/s, and slow reading already counts as stopped —
        /// while a click wants a looser radius around one point.
        public var stillRadiusPx: Int = 3

        public static let exitDelayRangeMs = 0...2000
        public static let accelerationRange = 0.5...2.0
        /// Distance beyond the dead zone (px) where every Acceleration scrolls at the
        /// same speed: nearer is slower with a steeper ramp, farther is faster.
        public static let accelerationReferencePx = 40.0
        public static let stillRadiusRangePx = 1...10

        public static func clampStillRadius(_ px: Int) -> Int {
            min(max(px, stillRadiusRangePx.lowerBound), stillRadiusRangePx.upperBound)
        }

        public var exitDelaySeconds: TimeInterval { Double(exitDelayMs) / 1000 }

        public init() {}

        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            let d = AutoScroll()
            deadZonePx      = try c.decodeIfPresent(Double.self, forKey: .deadZonePx)      ?? d.deadZonePx
            base            = try c.decodeIfPresent(Double.self, forKey: .base)            ?? d.base
            boost           = try c.decodeIfPresent(Double.self, forKey: .boost)           ?? d.boost
            let rawAcceleration = try c.decodeIfPresent(Double.self, forKey: .accelerationExponent)
                ?? d.accelerationExponent
            accelerationExponent = min(max(rawAcceleration, Self.accelerationRange.lowerBound),
                                       Self.accelerationRange.upperBound)
            maxSpeedPerTick = try c.decodeIfPresent(Double.self, forKey: .maxSpeedPerTick) ?? d.maxSpeedPerTick
            // Guard against a bad/hand-edited value inverting or exploding scroll.
            let rawIntensity = try c.decodeIfPresent(Double.self, forKey: .intensity) ?? d.intensity
            intensity = min(max(rawIntensity, 0.05), 5.0)
            clickOnExit = try c.decodeIfPresent(Bool.self, forKey: .clickOnExit) ?? d.clickOnExit
            let rawExitDelay = try c.decodeIfPresent(Int.self, forKey: .exitDelayMs) ?? d.exitDelayMs
            exitDelayMs = min(max(rawExitDelay, Self.exitDelayRangeMs.lowerBound),
                              Self.exitDelayRangeMs.upperBound)
            stillRadiusPx = Self.clampStillRadius(
                try c.decodeIfPresent(Int.self, forKey: .stillRadiusPx) ?? d.stillRadiusPx)
        }
    }
}

// MARK: - Appearance

extension Settings {
    public struct Appearance: Codable, Equatable {
        /// Which icon set the panel buttons use.
        public enum IconStyle: String, Codable, CaseIterable, Equatable {
            case custom   // the project's own vector glyphs (Resources/icons)
            case system   // macOS SF Symbols
        }

        public var audio: Bool = true
        /// Audio feedback volume, 0.0–1.0.
        public var audioVolume: Double = 1.0
        /// Name of the macOS system sound played on click (e.g. "Tink", "Pop").
        public var clickSound: String = "Tink"
        /// Sound played when a panel button is armed — the confirmation that the
        /// dwell landed on the button you meant. `"None"` plays nothing.
        ///
        /// Kept apart from `clickSound`, and meant to be a different kind of
        /// sound: arming happens moments before the click, and if the two sound
        /// alike they stop being two events.
        public var armSound: String = "Purr"
        /// Loudness of the arming sound, 0.0–1.0, independent of `audioVolume`.
        /// The confirmation belongs well under the click — audible, not
        /// attention-taking — and one shared volume could not say that.
        public var armVolume: Double = 0.25
        /// Show a brief expanding ripple at the cursor when a click/drag fires.
        public var clickFeedback: Bool = true
        /// Panel opacity 0–255 (255 = fully opaque).
        public var transparency: Int = 255
        /// Panel button icon set. Defaults to the project's custom glyphs.
        public var iconStyle: IconStyle = .custom
        /// Icon size multiplier relative to each button's default glyph size.
        /// 1.0 = default; user-tunable in 5% steps.
        public var iconScale: Double = 1.0
        /// Leave the panel and its overlays (anchor dot, click ripple) out of
        /// screenshots and screen recordings; they stay on screen. Off, they can
        /// be photographed.
        public var hideFromCapture: Bool = true
        /// While a film plays full screen, fade the panel almost away until the
        /// pointer comes to it.
        public var fadeDuringVideo: Bool = true
        /// Fade the panel almost away after the pointer has stood still for
        /// `idleFadeSeconds`; any movement brings it back.
        public var fadeWhenIdle: Bool = true
        /// How long the pointer must stand still before `fadeWhenIdle` fades:
        /// 1 to 60 minutes, set in whole minutes.
        public var idleFadeSeconds: Int = 300

        public init() {}

        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            let d = Appearance()
            audio         = try c.decodeIfPresent(Bool.self, forKey: .audio)         ?? d.audio
            let rawVol    = try c.decodeIfPresent(Double.self, forKey: .audioVolume) ?? d.audioVolume
            audioVolume   = min(max(rawVol, 0), 1)
            clickSound    = try c.decodeIfPresent(String.self, forKey: .clickSound) ?? d.clickSound
            armSound      = try c.decodeIfPresent(String.self, forKey: .armSound)   ?? d.armSound
            let rawArmVol = try c.decodeIfPresent(Double.self, forKey: .armVolume)  ?? d.armVolume
            armVolume     = min(max(rawArmVol, 0), 1)
            clickFeedback = try c.decodeIfPresent(Bool.self, forKey: .clickFeedback) ?? d.clickFeedback
            transparency  = try c.decodeIfPresent(Int.self,  forKey: .transparency)  ?? d.transparency
            iconStyle    = try c.decodeIfPresent(IconStyle.self, forKey: .iconStyle) ?? d.iconStyle
            // Guard against a hand-edited value shrinking icons to nothing or huge.
            let rawScale = try c.decodeIfPresent(Double.self, forKey: .iconScale) ?? d.iconScale
            iconScale = min(max(rawScale, 0.5), 2.0)
            hideFromCapture = try c.decodeIfPresent(Bool.self, forKey: .hideFromCapture) ?? d.hideFromCapture
            fadeDuringVideo = try c.decodeIfPresent(Bool.self, forKey: .fadeDuringVideo) ?? d.fadeDuringVideo
            fadeWhenIdle = try c.decodeIfPresent(Bool.self, forKey: .fadeWhenIdle) ?? d.fadeWhenIdle
            let rawIdle = try c.decodeIfPresent(Int.self, forKey: .idleFadeSeconds) ?? d.idleFadeSeconds
            idleFadeSeconds = min(max(rawIdle, 60), 3600)
        }
    }
}

// MARK: - Panel geometry

extension Settings {
    /// Panel layout & geometry. `items` is the ordered, user-configurable list of
    /// buttons — its order IS the on-screen order; adding/removing an item adds or
    /// removes the button.
    public struct Panel: Codable, Equatable {
        /// Layout direction: buttons stacked top→bottom or left→right.
        public enum Orientation: String, Codable, CaseIterable, Equatable {
            case vertical
            case horizontal
        }

        /// Panel width in points (AppKit units; pixels derive via the screen's scale).
        /// Buttons are square, so this is also each button's height.
        public var width: Int = 50
        /// Top-left position of the panel (points from the top of the screen).
        public var positionY: Int = 204
        /// Top-left X (points from the left). nil = dock to the right edge (default).
        /// Set once the user drags the panel, so its place is remembered.
        public var positionX: Int? = nil
        /// Panel layout direction. Defaults to vertical (the PNC-style column).
        public var orientation: Orientation = .vertical
        /// Start the panel collapsed (only the ON/OFF button showing) on launch.
        public var launchCollapsed: Bool = false
        /// Ordered buttons shown on the panel. Defaults to the confirmed PNC layout.
        public var items: [PanelItem] = Panel.defaultItems

        /// Confirmed default layout (top → bottom): ON/OFF, LEFT, RIGHT, DOUBLE,
        /// DRAG, MIDDLE. KEYBOARD is intentionally NOT here — it will live on a
        /// separate panel later (see normalize, which strips it from any layout).
        public static let defaultItems: [PanelItem] = [
            .command(.togglePanel),
            .action(.left),
            .action(.right),
            .action(.doubleClick),
            .action(.leftDrag),
            .action(.middle),
        ]

        public init() {}

        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            let d = Panel()
            width       = try c.decodeIfPresent(Int.self, forKey: .width)     ?? d.width
            positionY   = try c.decodeIfPresent(Int.self, forKey: .positionY) ?? d.positionY
            positionX   = try c.decodeIfPresent(Int.self, forKey: .positionX)
            orientation = try c.decodeIfPresent(Orientation.self, forKey: .orientation) ?? d.orientation
            launchCollapsed = try c.decodeIfPresent(Bool.self, forKey: .launchCollapsed) ?? d.launchCollapsed
            // Decode items leniently: unknown ids (e.g. from a newer build) are
            // dropped rather than throwing — a single bad token must NOT discard the
            // whole Panel (which would also lose width/positionY). Then normalize.
            if let ids = try c.decodeIfPresent([String].self, forKey: .items) {
                items = Panel.normalize(ids.compactMap(PanelItem.init(id:)))
            } else {
                items = d.items
            }
        }

        /// Guarantee a usable layout: drop duplicates (keeping first occurrence) and
        /// fall back to the default layout if the result would be empty. ON/OFF is
        /// NOT forced in — the user may remove it (the panel then can't be collapsed
        /// or dragged, but it's re-addable, and Settings is always reachable from the
        /// menu-bar icon, so this can't lock the user out). But WHEN present, ON/OFF
        /// is pinned to the front — it is always the first button.
        public static func normalize(_ items: [PanelItem]) -> [PanelItem] {
            var seen = Set<PanelItem>()
            var result = items.filter { seen.insert($0).inserted }
            // KEYBOARD is being moved to a dedicated panel — strip it from the main
            // panel's layout wherever it appears (defaults, saved JSON, editor).
            result.removeAll { $0 == .command(.launchKeyboard) }
            if result.isEmpty { return defaultItems }
            // Pin ON/OFF first if it's present.
            if let i = result.firstIndex(of: .command(.togglePanel)), i != 0 {
                result.remove(at: i)
                result.insert(.command(.togglePanel), at: 0)
            }
            return result
        }
    }
}

// MARK: - Commands (one-shot panel buttons)

extension Settings {
    /// What the KEYBOARD button launches. The user picks one of three targets.
    public enum KeyboardTarget: Equatable {
        /// macOS built-in Accessibility Keyboard (Settings → Accessibility → Keyboard).
        case accessibilityKeyboard
        /// macOS Keyboard Viewer (the standard on-screen virtual keyboard).
        case keyboardViewer
        /// A third-party app, by file path or bundle identifier.
        case customApp(path: String)
    }

    public struct Commands: Codable, Equatable {
        /// Target launched by the KEYBOARD button. Defaults to the built-in
        /// Accessibility Keyboard (the most likely fit for a hands-free user).
        public var keyboard: KeyboardTarget = .accessibilityKeyboard

        public init() {}

        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            let d = Commands()
            keyboard = try c.decodeIfPresent(KeyboardTarget.self, forKey: .keyboard) ?? d.keyboard
        }
    }
}

// KeyboardTarget persists as { "mode": "...", "path": "..." } — path only for custom.
extension Settings.KeyboardTarget: Codable {
    private enum CodingKeys: String, CodingKey { case mode, path }
    private enum Mode: String, Codable { case accessibilityKeyboard, keyboardViewer, customApp }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        // Missing/unknown mode falls back to the safe default rather than throwing
        // (consistent with the resilient-decode doctrine).
        switch (try? c.decodeIfPresent(Mode.self, forKey: .mode)) ?? .accessibilityKeyboard {
        case .accessibilityKeyboard: self = .accessibilityKeyboard
        case .keyboardViewer:        self = .keyboardViewer
        case .customApp:             self = .customApp(path: try c.decodeIfPresent(String.self, forKey: .path) ?? "")
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .accessibilityKeyboard: try c.encode(Mode.accessibilityKeyboard, forKey: .mode)
        case .keyboardViewer:        try c.encode(Mode.keyboardViewer, forKey: .mode)
        case .customApp(let path):
            try c.encode(Mode.customApp, forKey: .mode)
            try c.encode(path, forKey: .path)
        }
    }
}

// MARK: - Adaptive dwell calibration
//
// Confirmed by the PNC author: PNC does not set the desktop dwell time directly —
// it computes it from a per-user baseline speed measurement:
//
//     DwellTimeMouse = Int(DwellMultiplier * Sensitivity_Twips / AverageVelocity)
//
// Slower movers get a longer dwell, faster movers a shorter one — that
// auto-adaptation is what makes PNC comfortable for hours. We keep this as pure
// arithmetic in the core; the baseline speed test (measuring averageVelocity) and
// the calibration UI live in the macOS app. Units are re-derived for macOS
// (twips → points); `multiplier` must be re-tuned on a Mac so a user's measured
// velocity lands near their comfortable dwell. Disabled by default → manual fallback.

extension Settings {
    public struct Calibration: Codable, Equatable {
        /// When false, the manual `timing.dwellTimeMouseMs` is used (default).
        public var enabled: Bool = false
        /// Per-user cursor speed from the baseline test (points/sec). 0 = not measured.
        public var averageVelocity: Double = 0
        /// Responsiveness scalar. Placeholder; must be tuned during macOS calibration
        /// so real measured velocities produce comfortable dwell times.
        public var multiplier: Double = 76

        public init() {}

        public init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            let d = Calibration()
            enabled         = try c.decodeIfPresent(Bool.self,   forKey: .enabled)         ?? d.enabled
            averageVelocity = try c.decodeIfPresent(Double.self, forKey: .averageVelocity) ?? d.averageVelocity
            multiplier      = try c.decodeIfPresent(Double.self, forKey: .multiplier)      ?? d.multiplier
        }

        /// Computed dwell (ms) from the formula, or nil if calibration can't produce
        /// a usable value (disabled, or velocity not yet measured). Clamped to ≥ 1ms.
        public func computedDwellMs(sensitivity: Int) -> Int? {
            guard enabled, averageVelocity > 0 else { return nil }
            let ms = multiplier * Double(sensitivity) / averageVelocity
            return max(1, Int(ms))
        }
    }
}

// MARK: - Persistence

extension Settings {
    public static func load(from data: Data) throws -> Settings {
        try JSONDecoder().decode(Settings.self, from: data)
    }

    public func jsonData() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(self)
    }
}
