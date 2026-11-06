import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let gamma = Gamma()
    private var menuBar: MenuBar?
    private var sigterm: DispatchSourceSignal?
    private static let warmthKey = "warmth"

    func applicationDidFinishLaunching(_ notification: Notification) {
        let saved = UserDefaults.standard.double(forKey: Self.warmthKey) // 0 on first launch
        gamma.start(warmth: saved)

        menuBar = MenuBar(
            warmth: saved,
            onChange: { [gamma] warmth in
                gamma.set(warmth: warmth)
                UserDefaults.standard.set(warmth, forKey: Self.warmthKey)
            },
            onOpen: { [gamma] in gamma.apply() } // cheap safety net if macOS reset the curves
        )

        // Plugged in, unplugged, resolution or arrangement changed: re-read the curves.
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [gamma] _ in gamma.displaysChanged() }

        // macOS can reset the curves on wake, unlock and user switching; put the tint
        // back right away and once more after the displays settle.
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification,
                     NSWorkspace.sessionDidBecomeActiveNotification] {
            workspace.addObserver(forName: name, object: nil, queue: .main) { [gamma] _ in
                gamma.apply()
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { gamma.apply() }
            }
        }

        // `pkill`, logout and shutdown send SIGTERM: quit normally so the screen is restored.
        signal(SIGTERM, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        source.setEventHandler { NSApp.terminate(nil) }
        source.resume()
        sigterm = source

        LoginItem.registerOnFirstLaunch()
    }

    func applicationWillTerminate(_ notification: Notification) {
        gamma.restore()
    }
}
