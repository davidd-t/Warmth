import Testing
@testable import WarmthCore

// Expected values were worked out by hand (Python, Tanner Helland's blackbody
// fit, normalised to 6500 K), not with the code under test.

private func close(_ a: Float, _ b: Float, _ tol: Float = 0.001) -> Bool { abs(a - b) <= tol }

@Test func sliderAtZeroLeavesTheScreenUntouched() {
    let t = tint(warmth: 0)
    #expect(close(t.red, 1, 1e-6))
    #expect(close(t.green, 1, 1e-6))
    #expect(close(t.blue, 1, 1e-6))
}

@Test func sliderAtFullIsNearlyRed() {
    let t = tint(warmth: 1) // ~661 K
    #expect(t.red == 1)
    #expect(close(t.green, 0.1052))
    #expect(t.blue == 0)
}

@Test func halfwayIsTodaysWarmest() {
    let t = tint(warmth: 0.5) // 1200 K, the old warm end
    #expect(t.red == 1)
    #expect(close(t.green, 0.3387))
    #expect(t.blue == 0)
}

@Test func sliderSpacingIsEvenInMiredsNotKelvin() {
    let quarter = tint(warmth: 0.25) // 2026 K
    #expect(quarter.red == 1)
    #expect(close(quarter.green, 0.5437))
    #expect(close(quarter.blue, 0.0698))

    let threeQuarters = tint(warmth: 0.75) // 852 K
    #expect(close(threeQuarters.green, 0.2048))
    #expect(threeQuarters.blue == 0)
}

@Test func moreWarmthNeverAddsBlueOrGreenOrDimsRed() {
    var previous = tint(warmth: 0)
    for step in 1...100 {
        let t = tint(warmth: Double(step) / 100)
        #expect(t.red == 1)
        #expect(t.green <= previous.green)
        #expect(t.blue <= previous.blue)
        previous = t
    }
}

@Test func outOfRangeSliderValuesAreClamped() {
    #expect(tint(warmth: -0.5) == tint(warmth: 0))
    #expect(tint(warmth: 1.5) == tint(warmth: 1))
    #expect(tint(warmth: .nan) == tint(warmth: 0))
}

// MARK: Warmth and dimming together

private func scaled(_ t: Tint, _ k: Float) -> Tint { Tint(red: t.red * k, green: t.green * k, blue: t.blue * k) }
private func same(_ a: Tint, _ b: Tint) -> Bool { close(a.red, b.red, 1e-6) && close(a.green, b.green, 1e-6) && close(a.blue, b.blue, 1e-6) }

@Test func dimmingMultipliesWarmth() {
    #expect(same(channelScales(warmth: 0.5, imageLevel: 0.5, isBuiltIn: true), scaled(tint(warmth: 0.5), 0.5)))
}

@Test func noWarmthGivesPlainDimming() {
    #expect(same(channelScales(warmth: 0, imageLevel: 0.1, isBuiltIn: true), Tint(red: 0.1, green: 0.1, blue: 0.1)))
}

@Test func externalDisplayIgnoresDimming() {
    #expect(same(channelScales(warmth: 0.5, imageLevel: 0.1, isBuiltIn: false), tint(warmth: 0.5)))
}

@Test func fullImageLevelIsJustWarmth() {
    #expect(same(channelScales(warmth: 0.3, imageLevel: 1, isBuiltIn: true), tint(warmth: 0.3)))
}

// MARK: Noticing a curve something else replaced

@Test func resetToNormalWhileWarmIsNoticed() {
    let ours = tint(warmth: 0.5) // red stays 1, so red alone can't tell
    #expect(curveDrifted(actualTop: Tint(red: 1, green: 1, blue: 1),
                         baselineTop: Tint(red: 1, green: 1, blue: 1), scales: ours))
}

@Test func foreignWarmCurveIsNoticed() {
    #expect(curveDrifted(actualTop: Tint(red: 1, green: 0.6, blue: 0.2),
                         baselineTop: Tint(red: 1, green: 1, blue: 1), scales: tint(warmth: 0.5)))
}

@Test func ourOwnCurveIsLeftAlone() {
    let s = channelScales(warmth: 0.7, imageLevel: 0.4, isBuiltIn: true)
    let base = Tint(red: 0.98, green: 0.99, blue: 1)
    let ours = Tint(red: base.red * s.red, green: base.green * s.green, blue: base.blue * s.blue)
    #expect(!curveDrifted(actualTop: ours, baselineTop: base, scales: s))
}

// MARK: Turned off

@Test func turnedOffGivesNormalColours() {
    #expect(same(channelScales(warmth: 0.8, imageLevel: 0.1, isBuiltIn: true, enabled: false),
                 Tint(red: 1, green: 1, blue: 1)))
}

@Test func turnedOffExternalDisplayIsNormalToo() {
    #expect(same(channelScales(warmth: 0.8, imageLevel: 0.1, isBuiltIn: false, enabled: false),
                 Tint(red: 1, green: 1, blue: 1)))
}
