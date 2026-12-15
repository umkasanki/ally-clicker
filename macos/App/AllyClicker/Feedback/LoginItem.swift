import Foundation
import ServiceManagement

// Start-at-login via SMAppService. Registers the main app bundle as a login item;
// the system persists the state, so we read/write it directly rather than storing
// it in our own settings.
//
// The system keys the login item by bundle identifier and points it at whichever
// copy of the app last asked about it. A dev build in macos/build/ shares the
// identifier, so merely opening its Settings used to move the login item onto it —
// and once that folder was rebuilt or cleaned up, nothing started at login. Only
// an installed copy touches the login item.
enum LoginItem {
    /// True for a copy installed in an Applications folder — /Applications or
    /// ~/Applications — the only kind allowed to own the login item.
    static var isAvailable: Bool {
        Bundle.main.bundleURL.deletingLastPathComponent().lastPathComponent == "Applications"
    }

    static var isEnabled: Bool {
        guard isAvailable else { return false }
        return SMAppService.mainApp.status == .enabled
    }

    /// Point the login item back at this copy. Asking for the status is enough:
    /// the system then rebinds the item to the bundle that asked. Called at launch,
    /// so a dev build that grabbed the item is undone the next time the installed
    /// app starts.
    static func claim() {
        guard isAvailable else { return }
        _ = SMAppService.mainApp.status
    }

    /// Enable/disable launch at login. Returns false if the system rejected it.
    @discardableResult
    static func setEnabled(_ on: Bool) -> Bool {
        guard isAvailable else { return false }
        do {
            if on {
                if SMAppService.mainApp.status != .enabled { try SMAppService.mainApp.register() }
            } else {
                if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            }
            return true
        } catch {
            NSLog("AllyClicker: login-item toggle failed: \(error)")
            return false
        }
    }
}
