import AppKit
import WarmthCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let gamma = Gamma()
    private var menuBar: MenuBar?
    private var brightness: BrightnessController?
    private var upkeep: Timer?
    private var sigterm: DispatchSourceSignal?
    private static let warmthKey = "warmth"
    private static let enabledKey = "enabled" // Turn Off / Turn On; missing = on

    func applicationDidFinishLaunching(_ notification: Notification) {
        let saved = UserDefaults.standard.double(forKey: Self.warmthKey) // 0 on first launch
        let enabled = UserDefaults.standard.object(forKey: Self.enabledKey) as? Bool ?? true
        gamma.start(warmth: saved, enabled: enabled)

        // Brightness starts from the real backlight; extra darkness is never restored.
        brightness = BuiltInScreen(gamma: gamma).map { BrightnessController(screen: $0) }

        menuBar = MenuBar(
            warmth: saved,
            enabled: enabled,
            brightness: brightness,
            onChange: { [gamma] warmth in
                gamma.set(warmth: warmth)
                UserDefaults.standard.set(warmth, forKey: Self.warmthKey)
            },
            onEnabledChange: { [gamma] on in
                gamma.set(enabled: on)
                UserDefaults.standard.set(on, forKey: Self.enabledKey)
            },
            onOpen: { [gamma] in gamma.apply() } // cheap safety net if macOS reset the curves
        )

        // Four times a second, also while the menu is open: put the curves back if
        // something replaced them, and follow the brightness keys / Control Center.
        let timer = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.upkeepTick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        upkeep = timer

        // Plugged in, unplugged, resolution or arrangement changed: re-read the curves.
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [gamma] _ in MainActor.assumeIsolated { gamma.displaysChanged() } }

        // macOS can reset the curves on wake, unlock and user switching; put the tint
        // back right away and once more after the displays settle.
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification,
                     NSWorkspace.sessionDidBecomeActiveNotification] {
            workspace.addObserver(forName: name, object: nil, queue: .main) { [gamma] _ in
                MainActor.assumeIsolated { gamma.apply() }
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { MainActor.assumeIsolated { gamma.apply() } }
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

    private func upkeepTick() {
        gamma.ensureApplied()
        if menuBar?.brightnessSettled == true { brightness?.syncWithSystem() }
    }

    /// Warmth and extra dimming both go; the backlight stays where it is.
    func applicationWillTerminate(_ notification: Notification) {
        gamma.restore()
    }
}
