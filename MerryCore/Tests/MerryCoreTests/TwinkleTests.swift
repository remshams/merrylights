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

    /// Counts each time a light gets visibly brighter, by a tenth of the full brightness, within any one second.
    @Test(arguments: Carol.ID.allCases)
    func noCarolFlashesALightMoreThanTwiceASecond(id: Carol.ID) {
        let twinkle = Twinkle(pattern: .singAlong)
        let score = Carol.named(id).score
        for order in 0..<12 {
            var flashes: [Double] = []
            var low = 1.0
            var high = 1.0
            var isRising = true
            for frame in 0..<Int(score.duration * 60) {
                let time = Double(frame) / 60
                let notes = score.sounding(at: time).map { SungNote(pitch: $0.pitch, age: time - $0.start) }
                let level = twinkle.brightness(order: order, of: 12, variant: 0, at: time, notes: notes)
                if isRising {
                    high = max(high, level)
                    if level < high - 0.1 { (isRising, low) = (false, level) }
                } else {
                    low = min(low, level)
                    if level > low + 0.1 {
                        (isRising, high) = (true, level)
                        flashes.append(time)
                    }
                }
            }
            for (first, third) in zip(flashes, flashes.dropFirst(2)) {
                #expect(third - first > 0.95, "\(id) light \(order) at \(first) seconds")
            }
        }
    }

    @Test func alternateLightsTakeTurns() {
        let twinkle = Twinkle(pattern: .alternate, tempo: 0)
        // At a quarter flash per second, one second is the middle of the first half cycle.
        #expect(twinkle.brightness(order: 0, of: 10, variant: 0, at: 1) == 1)
        #expect(twinkle.brightness(order: 1, of: 10, variant: 0, at: 1) < 0.1)
        #expect(twinkle.brightness(order: 0, of: 10, variant: 0, at: 3) < 0.1)
        #expect(twinkle.brightness(order: 1, of: 10, variant: 0, at: 3) == 1)
    }

    @Test func theColorsTakeTurns() {
        let twinkle = Twinkle(pattern: .colorByColor, tempo: 1)
        func litVariants(at time: Double) -> [Int] {
            (0..<6).filter { twinkle.brightness(order: 0, of: 6, variant: $0, at: time) == 1 }
        }
        // At two flashes a second, a color stays on for three quarters of a second.
        #expect(litVariants(at: 0.1) == [0, 3])
        #expect(litVariants(at: 0.8) == [1, 4])
        #expect(litVariants(at: 1.6) == [2, 5])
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
