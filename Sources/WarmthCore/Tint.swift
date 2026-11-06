import Foundation

/// How much of each colour channel to keep, 0...1.
public struct Tint: Equatable, Sendable {
    public var red: Float
    public var green: Float
    public var blue: Float
}

/// The neutral end of the slider (daylight) and the warm end (deep orange, ~candle).
let neutralKelvin = 6500.0
let warmestKelvin = 1200.0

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
