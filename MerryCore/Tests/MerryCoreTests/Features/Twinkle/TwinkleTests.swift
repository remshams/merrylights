import Foundation
import Testing

@testable import MerryCore

struct TwinkleTests {
    /// A light that shows a pattern, from a time that may be long after the launch.
    struct Lit: CustomStringConvertible {
        let twinkle: Twinkle
        let order: Int
        let count: Int
        let start: Double

        var description: String {
            "\(twinkle.pattern) at tempo \(twinkle.tempo), light \(order) of \(count) from \(start)s"
        }
    }

    private static func lit(_ random: inout SeededRandom) -> Lit {
        let count = random.int(1...60)
        return Lit(
            twinkle: Twinkle(pattern: random.pick(TwinklePattern.allCases), tempo: random.double(-0.5...1.5)),
            order: random.int(0...count - 1), count: count, start: random.pick([0, random.double(0...100_000)]))
    }

    /// Photosensitive users can have seizures above three flashes a second. Looks at ten seconds, 120 times a second.
    @Test func noLightFlashesMoreThanTwiceASecond() {
        // Every light of a string at the fastest tempo, and every pattern at the ends of the slider and beyond.
        let fastest = TwinklePattern.allCases.flatMap { pattern in
            (0..<24).map { Lit(twinkle: Twinkle(pattern: pattern, tempo: 5), order: $0, count: 24, start: 0) }
                + [-1.0, 0, 1].map { Lit(twinkle: Twinkle(pattern: pattern, tempo: $0), order: 1, count: 24, start: 0) }
        }
        forAll(seed: 1, count: 150, edges: fastest, Self.lit) { lit in
            var rises = 0
            var wasBright = true
            for frame in 0..<1200 {
                let level = lit.twinkle.signal(
                    order: lit.order, of: lit.count, variant: lit.order, at: lit.start + Double(frame) / 120
                ).brightness
                guard (0...1).contains(level) else { return false }
                let isBright = level > 0.5
                if isBright && !wasBright { rises += 1 }
                wasBright = isBright
            }
            return rises <= 21
        }
    }

    /// The times when a light gets visibly brighter, by a tenth of the full brightness, while a score plays. Looks 60
    /// times a second.
    private static func flashes(of order: Int, playing score: Score) -> [Double] {
        let twinkle = Twinkle(pattern: .singAlong)
        var counter = FlashCounter()
        for frame in 0..<Int(score.duration * 60) {
            let time = Double(frame) / 60
            let notes = score.sounding(at: time).map { SungNote(pitch: $0.pitch, age: time - $0.start) }
            let level = twinkle.signal(order: order, of: 12, variant: 0, at: time, notes: notes).brightness
            counter.see(level, at: time)
        }
        return counter.flashes
    }

    /// The first time a light starts its third flash within a second, or nil.
    private static func tooFast(_ flashes: [Double]) -> Double? {
        zip(flashes, flashes.dropFirst(2)).first { $1 - $0 <= 0.95 }?.1
    }

    @Test(arguments: Carol.ID.allCases)
    func noCarolFlashesALightMoreThanTwiceASecond(id: Carol.ID) {
        let score = Carol.named(id).score
        for order in 0..<12 {
            let time = Self.tooFast(Self.flashes(of: order, playing: score))
            #expect(time == nil, "\(id) light \(order) at \(time ?? 0) seconds")
        }
    }

    private static func note(_ pitch: Int, at start: Double) -> Score.Note {
        Score.Note(pitch: pitch, start: start, length: 0.2, loudness: 1, isMelody: true)
    }

    /// A tune from a few tones, with octave jumps, chords and repeats closer than a carol has them.
    private static func restlessTune(_ random: inout SeededRandom) -> [Score.Note] {
        let tones = (0..<random.int(1...3)).map { _ in random.int(0...11) }
        var start = 0.0
        return (0..<random.int(2...30)).map { _ in
            start +=
                random.bool()
                ? random.pick([
                    0, 0.05, 0.25, ToneLights.shortestRepeat - 0.01, ToneLights.shortestRepeat,
                    ToneLights.shortestRepeat + 0.01, 1,
                ]) : random.double(0...ToneLights.shortestRepeat + 0.1)
            return Score.Note(
                pitch: 12 * random.int(4...6) + random.pick(tones), start: start, length: random.double(0.05...1),
                loudness: 1, isMelody: random.bool(0.8))
        }
    }

    /// Users add songs of their own, so the lights must stay slow whatever a song plays.
    @Test func noSongFlashesALightMoreThanTwiceASecond() {
        let edges = [
            (0..<40).map { Self.note(60, at: Double($0) / 10) },
            (0..<20).map { Self.note(60 + 12 * ($0 % 3), at: Double($0) / 5) },
            (0..<10).flatMap { strike in (60..<72).map { Self.note($0, at: Double(strike) * 0.3) } },
        ]
        forAll(seed: 2, edges: edges, Self.restlessTune) { notes in
            let score = Score(notes: notes)
            return (0..<12).allSatisfy { Self.tooFast(Self.flashes(of: $0, playing: score)) == nil }
        }
    }

    @Test func alternateLightsTakeTurns() {
        let twinkle = Twinkle(pattern: .alternate, tempo: 0)
        // At a quarter flash per second, one second is the middle of the first half cycle.
        #expect(twinkle.signal(order: 0, of: 10, variant: 0, at: 1).brightness == 1)
        #expect(twinkle.signal(order: 1, of: 10, variant: 0, at: 1).brightness < 0.1)
        #expect(twinkle.signal(order: 0, of: 10, variant: 0, at: 3).brightness < 0.1)
        #expect(twinkle.signal(order: 1, of: 10, variant: 0, at: 3).brightness == 1)
    }

    /// Issue 26: each step of a dragged slider moved the pattern to an unrelated place.
    @Test func aNewTempoMovesNoLight() {
        forAll(seed: 26) { random in
            (Self.lit(&random), (0..<20).map { _ in (after: random.double(0...0.5), tempo: random.double(-0.5...1.5)) })
        } holds: { lit, changes in
            var (twinkle, time) = (lit.twinkle, 829_000_000 + lit.start)
            func level() -> Double {
                twinkle.signal(order: lit.order, of: lit.count, variant: lit.order, at: time).brightness
            }
            return changes.allSatisfy { change in
                time += change.after
                let before = level()
                twinkle.setTempo(change.tempo, at: Date(timeIntervalSinceReferenceDate: time))
                return twinkle.tempo == change.tempo && abs(level() - before) < 1e-3
            }
        }
    }

    @Test func thePatternGoesOnAtTheNewTempo() {
        var twinkle = Twinkle(pattern: .alternate, tempo: 0)
        // The middle of the first half cycle. From here, two flashes a second take a quarter of a second to the middle
        // of the other half.
        twinkle.setTempo(1, at: Date(timeIntervalSinceReferenceDate: 1))
        let levels = [1, 1.25, 1.5].map { twinkle.signal(order: 0, of: 10, variant: 0, at: $0).brightness }
        #expect(levels[0] == 1)
        #expect(levels[1] < 0.1)
        #expect(levels[2] == 1)
    }

    @Test func theColorsTakeTurns() {
        let twinkle = Twinkle(pattern: .colorByColor, tempo: 1)
        func litVariants(at time: Double) -> [Int] {
            (0..<6).filter { twinkle.signal(order: 0, of: 6, variant: $0, at: time).brightness == 1 }
        }
        // At two flashes a second, a color stays on for three quarters of a second.
        #expect(litVariants(at: 0.1) == [0, 3])
        #expect(litVariants(at: 0.8) == [1, 4])
        #expect(litVariants(at: 1.6) == [2, 5])
    }

    @Test func aSungNoteLightsOnlyItsOwnLights() {
        let twinkle = Twinkle(pattern: .singAlong)
        let levels = (0..<12).map {
            twinkle.signal(order: $0, of: 12, variant: 0, at: 0, notes: [SungNote(pitch: 67, age: 0)]).brightness
        }
        #expect(levels.count { $0 > 0.9 } == 1)
        #expect(levels.count { $0 < 0.2 } == 11)
    }

    @Test func aSungNoteFades() {
        let twinkle = Twinkle(pattern: .singAlong)
        let lit = (0..<12).first {
            twinkle.signal(order: $0, of: 12, variant: 0, at: 0, notes: [SungNote(pitch: 60, age: 0)]).brightness == 1
        }
        let later = twinkle.signal(
            order: lit ?? 0, of: 12, variant: 0, at: 1, notes: [SungNote(pitch: 60, age: 0.6)]
        ).brightness
        #expect(later > 0.16 && later < 0.5)
    }

    @Test func singAlongTwinklesWithoutMusic() {
        let twinkle = Twinkle(pattern: .singAlong)
        let levels = Set((0..<20).map { twinkle.signal(order: $0, of: 20, variant: 0, at: 4).brightness })
        #expect(levels.count > 5)
    }

    @Test @MainActor func thePatternIsRemembered() {
        let preferences = InMemoryPreferences()
        TwinkleStore(preferences: preferences).twinkle.pattern = .chase
        #expect(TwinkleStore(preferences: preferences).twinkle.pattern == .chase)
    }
}

struct TwinkleWordingTests {
    @Test(arguments: [TwinklePattern.allCases.map(\.name), TwinklePattern.allCases.map(\.blurb)])
    func everyChoiceReadsDifferently(texts: [String]) {
        expectDistinctWording(texts)
    }
}
