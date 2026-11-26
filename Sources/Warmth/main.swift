import AppKit
import os

private let logger = Logger(subsystem: "local.warmth", category: "app")
func log(_ message: String) { logger.log("\(message, privacy: .public)") }

// Exactly one copy may run: two copies would fight over the screen's colour curves.
let myPid = ProcessInfo.processInfo.processIdentifier
if NSRunningApplication.runningApplications(withBundleIdentifier: "local.warmth")
    .contains(where: { $0.processIdentifier != myPid }) {
    log("another Warmth is already running, exiting")
    exit(0)
}

let app = NSApplication.shared
let delegate = MainActor.assumeIsolated { AppDelegate() }
app.delegate = delegate
app.setActivationPolicy(.accessory) // menu bar only: no Dock icon, not in Cmd+Tab
app.run()
