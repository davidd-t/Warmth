import CoreGraphics
import WarmthCore

/// Warms every display by scaling the display's own calibrated colour curve (its
/// gamma table), the way f.lux does. A calibrated screen keeps its calibration and
/// only gets warmer; nothing is drawn over the screen.
final class Gamma {
    private struct Curve { var red, green, blue: [CGGammaValue] }

    /// Each display's untinted curve, read once while none of our tint is applied.
    private var baselines: [CGDirectDisplayID: Curve] = [:]
    private(set) var warmth: Double = 0

    /// Starts from the displays' own ColorSync curves (clearing anything a crashed
    /// run left behind) and applies `warmth`.
    func start(warmth: Double) {
        CGDisplayRestoreColorSyncSettings()
        baselines.removeAll()
        set(warmth: warmth)
    }

    func set(warmth: Double) {
        self.warmth = warmth
        apply()
    }

    /// (Re)applies the current tint, e.g. after macOS reset the curves on wake.
    func apply() {
        let t = tint(warmth: warmth)
        for id in onlineDisplays() {
            guard let base = baseline(for: id) else { continue }
            let red = base.red.map { $0 * t.red }
            let green = base.green.map { $0 * t.green }
            let blue = base.blue.map { $0 * t.blue }
            let err = CGSetDisplayTransferByTable(id, UInt32(red.count), red, green, blue)
            if err != .success { log("could not tint display \(id): CGError \(err.rawValue)") }
        }
    }

    /// A display was added, removed or reconfigured: re-read every display's own
    /// curve from ColorSync and tint again.
    func displaysChanged() {
        log("displays changed, re-reading their curves")
        start(warmth: warmth)
    }

    /// Puts every display back to its own ColorSync curve.
    func restore() {
        CGDisplayRestoreColorSyncSettings()
    }

    private func baseline(for id: CGDirectDisplayID) -> Curve? {
        if let curve = baselines[id] { return curve }
        let capacity = CGDisplayGammaTableCapacity(id)
        guard capacity > 0 else { return nil }
        var red = [CGGammaValue](repeating: 0, count: Int(capacity))
        var green = red, blue = red
        var count: UInt32 = 0
        guard CGGetDisplayTransferByTable(id, capacity, &red, &green, &blue, &count) == .success,
              count > 0 else {
            log("display \(id) has no readable gamma table")
            return nil
        }
        let n = Int(count)
        let curve = Curve(red: Array(red.prefix(n)), green: Array(green.prefix(n)), blue: Array(blue.prefix(n)))
        baselines[id] = curve
        return curve
    }

    private func onlineDisplays() -> [CGDirectDisplayID] {
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(0, nil, &count) == .success, count > 0 else { return [] }
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetOnlineDisplayList(count, &ids, &count) == .success else { return [] }
        return Array(ids.prefix(Int(count)))
    }
}
