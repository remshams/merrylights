import Testing

@testable import MerryCore

struct TwinkleTests {
    @Test(arguments: TwinklePattern.allCases)
    func brightnessStaysInRange(pattern: TwinklePattern) {
        let twinkle = Twinkle(pattern: pattern, tempo: 1)
        for order in 0..<40 {
            for frame in 0..<300 {
                let level = twinkle.brightness(order: order, of: 40, variant: order, at: Double(frame) / 30)
                #expect((0...1).contains(level))
            }
        }
    }

    /// Photosensitive users can have seizures above three flashes a second.
    @Test(arguments: TwinklePattern.allCases)
    func noLightFlashesMoreThanTwiceASecond(pattern: TwinklePattern) {
        let twinkle = Twinkle(pattern: pattern, tempo: 5)
        for order in 0..<24 {
            var rises = 0
            var wasBright = true
            for frame in 0..<1200 {
                let isBright = twinkle.brightness(order: order, of: 24, variant: order, at: Double(frame) / 120) > 0.5
                if isBright && !wasBright { rises += 1 }
                wasBright = isBright
            }
            #expect(rises <= 21, "\(pattern) light \(order) flashed \(rises) times in 10 seconds")
        }
    }

    /// Songs repeat notes at any speed, so the fade has to hold the limit.
    @Test(arguments: [0.1, 0.25, 0.37, 0.45, 0.5, 0.6])
    func aRepeatedNoteFlashesAtMostTwiceASecond(interval: Double) {
        let twinkle = Twinkle(pattern: .singAlong)
        var rises = 0
        var wasBright = true
        for frame in 0..<1200 {
            let age = (Double(frame) / 120).truncatingRemainder(dividingBy: interval)
            let notes = [SungNote(pitch: 60, age: age)]
            let isBright = twinkle.brightness(order: 0, of: 12, variant: 0, at: 0, notes: notes) > 0.5
            if isBright && !wasBright { rises += 1 }
            wasBright = isBright
        }
        #expect(rises <= 20)
    }

    @Test func alternateLightsTakeTurns() {
        let twinkle = Twinkle(pattern: .alternate, tempo: 0)
        // At a quarter flash per second, one second is the middle of the first half cycle.
        #expect(twinkle.brightness(order: 0, of: 10, variant: 0, at: 1) == 1)
        #expect(twinkle.brightness(order: 1, of: 10, variant: 0, at: 1) < 0.1)
        #expect(twinkle.brightness(order: 0, of: 10, variant: 0, at: 3) < 0.1)
        #expect(twinkle.brightness(order: 1, of: 10, variant: 0, at: 3) == 1)
    }

    @Test func aSungNoteLightsOnlyItsOwnLights() {
        let twinkle = Twinkle(pattern: .singAlong)
        let levels = (0..<12).map {
            twinkle.brightness(order: $0, of: 12, variant: 0, at: 0, notes: [SungNote(pitch: 67, age: 0)])
        }
        #expect(levels.count { $0 > 0.9 } == 1)
        #expect(levels.count { $0 < 0.2 } == 11)
    }

    @Test func aSungNoteFades() {
        let twinkle = Twinkle(pattern: .singAlong)
        let lit = (0..<12).first {
            twinkle.brightness(order: $0, of: 12, variant: 0, at: 0, notes: [SungNote(pitch: 60, age: 0)]) == 1
        }
        let later = twinkle.brightness(
            order: lit ?? 0, of: 12, variant: 0, at: 1, notes: [SungNote(pitch: 60, age: 0.6)])
        #expect(later > 0.16 && later < 0.5)
    }

    @Test func singAlongTwinklesWithoutMusic() {
        let twinkle = Twinkle(pattern: .singAlong)
        let levels = Set((0..<20).map { twinkle.brightness(order: $0, of: 20, variant: 0, at: 4) })
        #expect(levels.count > 5)
    }

    @Test @MainActor func thePatternIsRemembered() {
        let preferences = InMemoryPreferences()
        TwinkleStore(preferences: preferences).twinkle.pattern = .chase
        #expect(TwinkleStore(preferences: preferences).twinkle.pattern == .chase)
    }
}
