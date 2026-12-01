import Foundation

/// How much of each colour channel to keep, 0...1.
public struct Tint: Equatable, Sendable {
    public var red: Float
    public var green: Float
    public var blue: Float

    public init(red: Float, green: Float, blue: Float) {
        self.red = red
        self.green = green
        self.blue = blue
    }
}

/// The neutral end of the slider (daylight) and the warm end (nearly red: ~10% green, no blue).
/// The warm end sits as far past 1200 K (deep orange) as daylight sits before it, in mireds,
/// so 1200 K lands exactly halfway along the slider.
let neutralKelvin = 6500.0
let warmestKelvin = 1e6 / (2 * (1e6 / 1200) - 1e6 / neutralKelvin) // ≈ 661 K

/// Slider position 0...1 → channel multipliers. 0 is exactly neutral.
/// The slider moves evenly in mireds (1/K), which is how the eye judges
/// colour-temperature steps, so each bit of travel looks like a similar change.
public func tint(warmth: Double) -> Tint {
    let warmth = warmth.isNaN ? 0 : min(1, max(0, warmth))
    let neutralMired = 1e6 / neutralKelvin
    let warmestMired = 1e6 / warmestKelvin
    let kelvin = 1e6 / (neutralMired + (warmestMired - neutralMired) * warmth)

    let white = blackbody(kelvin: neutralKelvin)
    let c = blackbody(kelvin: kelvin)
    return Tint(red: Float(min(1, c.r / white.r)),
                green: Float(min(1, c.g / white.g)),
                blue: Float(min(1, c.b / white.b)))
}

/// Tanner Helland's fit of blackbody colour, 0...255 per channel, for 1000–40000 K.
private func blackbody(kelvin: Double) -> (r: Double, g: Double, b: Double) {
    let t = kelvin / 100
    let r = t <= 66 ? 255 : 329.698727446 * pow(t - 60, -0.1332047592)
    let g = t <= 66 ? 99.4708025861 * log(t) - 161.1195681661
                    : 288.1221695283 * pow(t - 60, -0.0755148492)
    let b = t >= 66 ? 255 : t <= 19 ? 0 : 138.5177312231 * log(t - 10) - 305.0447927307
    func clamp(_ x: Double) -> Double { max(0, min(255, x)) }
    return (clamp(r), clamp(g), clamp(b))
}

/// Channel multipliers for one display: the warmth tint, times the Brightness
/// slider's extra dimming on the built-in display only. Turned off: the display's own colours.
public func channelScales(warmth: Double, imageLevel: Double, isBuiltIn: Bool, enabled: Bool = true) -> Tint {
    guard enabled else { return Tint(red: 1, green: 1, blue: 1) }
    let t = tint(warmth: warmth)
    guard isBuiltIn else { return t }
    let k = Float(imageLevel.isNaN ? 1 : min(1, max(0, imageLevel)))
    return Tint(red: t.red * k, green: t.green * k, blue: t.blue * k)
}

/// Whether a display's curve no longer ends where ours should (top entry per channel):
/// something reset or replaced it, so it needs rewriting.
public func curveDrifted(actualTop: Tint, baselineTop: Tint, scales: Tint, tolerance: Float = 0.002) -> Bool {
    abs(actualTop.red - baselineTop.red * scales.red) > tolerance
        || abs(actualTop.green - baselineTop.green * scales.green) > tolerance
        || abs(actualTop.blue - baselineTop.blue * scales.blue) > tolerance
}
