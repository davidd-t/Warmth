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

@Test func sliderAtFullIsDeepOrangeWithNoBlue() {
    let t = tint(warmth: 1) // 1200 K
    #expect(t.red == 1)
    #expect(close(t.green, 0.3387))
    #expect(t.blue == 0)
}

@Test func sliderSpacingIsEvenInMiredsNotKelvin() {
    let quarter = tint(warmth: 0.25) // 3089 K
    #expect(quarter.red == 1)
    #expect(close(quarter.green, 0.7088))
    #expect(close(quarter.blue, 0.4637))

    let half = tint(warmth: 0.5) // 2026 K
    #expect(close(half.green, 0.5437))
    #expect(close(half.blue, 0.0698))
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
