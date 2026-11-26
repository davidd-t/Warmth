import CoreGraphics
import Darwin
import WarmthCore

/// Apple's private DisplayServices framework — the same calls the brightness keys use.
/// Not public API, so a future macOS update could break it.
private enum DisplayServices {
    typealias GetBrightness = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    typealias SetBrightness = @convention(c) (CGDirectDisplayID, Float) -> Int32

    private static let handle = dlopen(
        "/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_LAZY)

    static let getBrightness: GetBrightness? = symbol("DisplayServicesGetBrightness")
    static let setBrightness: SetBrightness? = symbol("DisplayServicesSetBrightness")

    private static func symbol<T>(_ name: String) -> T? {
        guard let handle, let sym = dlsym(handle, name) else { return nil }
        return unsafeBitCast(sym, to: T.self)
    }
}

/// The MacBook's own screen, as the Brightness slider sees it: the real backlight via
/// DisplayServices, and extra dimming handed to `Gamma`, which folds it into the same
/// colour curve as the warmth.
@MainActor
final class BuiltInScreen: ScreenControlling {
    private let displayID: CGDirectDisplayID
    private let gamma: Gamma

    /// nil when there's no built-in display online (e.g. lid closed on an external one).
    init?(gamma: Gamma) {
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(0, nil, &count) == .success, count > 0 else { return nil }
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetOnlineDisplayList(count, &ids, &count) == .success,
              let id = ids.prefix(Int(count)).first(where: { CGDisplayIsBuiltin($0) != 0 }) else { return nil }
        displayID = id
        self.gamma = gamma
    }

    func readBacklight() -> Double? {
        guard let get = DisplayServices.getBrightness else { return nil }
        var value: Float = 0
        guard get(displayID, &value) == 0 else { return nil }
        return Double(value)
    }

    func setBacklight(_ value: Double) {
        _ = DisplayServices.setBrightness?(displayID, Float(min(max(value, 0), 1)))
    }

    func setImageLevel(_ value: Double) {
        gamma.set(builtInImageLevel: value)
    }
}
