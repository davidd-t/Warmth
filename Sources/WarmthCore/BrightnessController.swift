/// The real screen, as far as the controller is concerned.
@MainActor
public protocol ScreenControlling: AnyObject {
    /// Current backlight 0...1, or nil if it can't be read.
    func readBacklight() -> Double?
    func setBacklight(_ value: Double)
    /// 1 = normal image, lower = darker image.
    func setImageLevel(_ value: Double)
}

/// Owns the Brightness slider and keeps it, the screen, and the system's own
/// brightness controls (keys, Control Center) in agreement. Nothing is saved:
/// each launch starts from the real backlight, never extra dark.
@MainActor
public final class BrightnessController {
    /// Backlight differences smaller than this are read-back noise, not the user.
    static let changeTolerance = 0.01

    public private(set) var sliderPosition: Double
    public var onChange: (() -> Void)?

    private let screen: ScreenControlling

    public var isExtraDark: Bool { BrightnessMapping.isExtraDark(sliderPosition) }
    public var percent: Int { Int((sliderPosition * 100).rounded()) }

    public init(screen: ScreenControlling) {
        self.screen = screen
        sliderPosition = BrightnessMapping.sliderPosition(forBacklight: screen.readBacklight() ?? 1)
    }

    public func setSlider(_ position: Double) {
        apply(position)
    }

    /// Call periodically: follows brightness keys / Control Center.
    public func syncWithSystem() {
        guard let actual = screen.readBacklight() else { return }
        let expected = BrightnessMapping.output(forSlider: sliderPosition).backlight
        guard abs(actual - expected) > Self.changeTolerance else { return }
        let wasExtraDark = isExtraDark
        let newPosition = BrightnessMapping.sliderPosition(forBacklight: actual)
        // Screen switched off with the slider already at Apple's lowest: nothing new to show.
        if !wasExtraDark && abs(newPosition - sliderPosition) < 1e-9 { return }
        sliderPosition = newPosition
        if wasExtraDark { screen.setImageLevel(1) }
        onChange?()
    }

    /// Call after wake / display changes, when macOS may have wiped the dimming.
    public func reapplyDimming() {
        screen.setImageLevel(BrightnessMapping.output(forSlider: sliderPosition).imageLevel)
    }

    /// Call on quit: removes extra darkness, leaves the backlight alone.
    public func shutdown() {
        screen.setImageLevel(1)
    }

    private func apply(_ position: Double) {
        sliderPosition = min(max(position, 0), 1)
        let out = BrightnessMapping.output(forSlider: sliderPosition)
        screen.setBacklight(out.backlight)
        screen.setImageLevel(out.imageLevel)
        onChange?()
    }
}
