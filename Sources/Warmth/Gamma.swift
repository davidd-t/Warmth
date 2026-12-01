import CoreGraphics
import WarmthCore

/// The only code that writes the displays' colour curves (gamma tables). Each display's
/// own calibrated curve is scaled by the warmth tint, and the built-in display's also by
/// the Brightness slider's extra dimming, the way f.lux does. Warmth and dimming land in
/// one table, so neither can undo the other; nothing is drawn over the screen.
@MainActor
final class Gamma {
    private struct Curve { var red, green, blue: [CGGammaValue] }

    /// Each display's untinted curve, read once while none of our tint is applied.
    private var baselines: [CGDirectDisplayID: Curve] = [:]
    private(set) var warmth: Double = 0
    /// Brightness slider's image level for the built-in display: 1 = no extra dimming.
    private(set) var builtInImageLevel: Double = 1
    /// Turned off: every display shows its own normal colours (no warmth, no dimming).
    private(set) var enabled = true

    /// Starts from the displays' own ColorSync curves (clearing anything a crashed
    /// run left behind) and applies `warmth` and the current dimming, if `enabled`.
    func start(warmth: Double, enabled: Bool) {
        CGDisplayRestoreColorSyncSettings()
        baselines.removeAll()
        self.enabled = enabled
        set(warmth: warmth)
    }

    func set(enabled: Bool) {
        self.enabled = enabled
        apply()
    }

    func set(warmth: Double) {
        self.warmth = warmth
        apply()
    }

    func set(builtInImageLevel: Double) {
        self.builtInImageLevel = builtInImageLevel
        apply()
    }

    /// (Re)applies the current tint, e.g. after macOS reset the curves on wake.
    func apply() {
        for id in onlineDisplays() {
            guard let base = baseline(for: id) else { continue }
            write(id, base, scales(for: id))
        }
    }

    /// Cheap check for the upkeep timer: re-applies any display whose curve no longer
    /// ends where ours should (something else reset or replaced it).
    func ensureApplied() {
        for id in onlineDisplays() {
            guard let base = baseline(for: id), let current = readCurve(id),
                  let baseTop = top(of: base), let actualTop = top(of: current) else { continue }
            let s = scales(for: id)
            if curveDrifted(actualTop: actualTop, baselineTop: baseTop, scales: s) {
                write(id, base, s)
            }
        }
    }

    /// A display was added, removed or reconfigured: re-read every display's own
    /// curve from ColorSync and tint again.
    func displaysChanged() {
        log("displays changed, re-reading their curves")
        start(warmth: warmth, enabled: enabled)
    }

    /// Puts every display back to its own ColorSync curve.
    func restore() {
        CGDisplayRestoreColorSyncSettings()
    }

    /// The curve's last (brightest) entry per channel.
    private func top(of curve: Curve) -> Tint? {
        guard let r = curve.red.last, let g = curve.green.last, let b = curve.blue.last else { return nil }
        return Tint(red: r, green: g, blue: b)
    }

    private func scales(for id: CGDirectDisplayID) -> Tint {
        channelScales(warmth: warmth, imageLevel: builtInImageLevel,
                      isBuiltIn: CGDisplayIsBuiltin(id) != 0, enabled: enabled)
    }

    private func write(_ id: CGDirectDisplayID, _ base: Curve, _ t: Tint) {
        let red = base.red.map { $0 * t.red }
        let green = base.green.map { $0 * t.green }
        let blue = base.blue.map { $0 * t.blue }
        let err = CGSetDisplayTransferByTable(id, UInt32(red.count), red, green, blue)
        if err != .success { log("could not tint display \(id): CGError \(err.rawValue)") }
    }

    private func baseline(for id: CGDirectDisplayID) -> Curve? {
        if let curve = baselines[id] { return curve }
        guard let curve = readCurve(id) else {
            log("display \(id) has no readable gamma table")
            return nil
        }
        baselines[id] = curve
        return curve
    }

    private func readCurve(_ id: CGDirectDisplayID) -> Curve? {
        let capacity = CGDisplayGammaTableCapacity(id)
        guard capacity > 0 else { return nil }
        var red = [CGGammaValue](repeating: 0, count: Int(capacity))
        var green = red, blue = red
        var count: UInt32 = 0
        guard CGGetDisplayTransferByTable(id, capacity, &red, &green, &blue, &count) == .success,
              count > 0 else { return nil }
        let n = Int(count)
        return Curve(red: Array(red.prefix(n)), green: Array(green.prefix(n)), blue: Array(blue.prefix(n)))
    }

    private func onlineDisplays() -> [CGDirectDisplayID] {
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(0, nil, &count) == .success, count > 0 else { return [] }
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetOnlineDisplayList(count, &ids, &count) == .success else { return [] }
        return Array(ids.prefix(Int(count)))
    }
}
