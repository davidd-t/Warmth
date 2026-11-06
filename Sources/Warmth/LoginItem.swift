import Foundation
import ServiceManagement

/// Opens Warmth at login, so the tint comes back after a restart. Registered once,
/// on the first launch from /Applications; no toggle. Remove it in System Settings →
/// General → Login Items and it stays removed.
enum LoginItem {
    private static let doneKey = "registeredLoginItem"

    static func registerOnFirstLaunch() {
        guard Bundle.main.bundlePath.hasPrefix("/Applications/"),
              !UserDefaults.standard.bool(forKey: doneKey) else { return }
        do {
            try SMAppService.mainApp.register()
            UserDefaults.standard.set(true, forKey: doneKey)
            log("registered login item")
        } catch {
            log("could not register login item: \(error.localizedDescription)")
        }
    }
}
