import Foundation
import Testing

@testable import MerryCore

struct ToneDetectorTests {
    private static let rate = 48_000.0

    /// Pitches as MIDI numbers that sound together, 0.2 loud each.
    private static func sound(_ pitches: [Int], seconds: Double, loudness: Double = 0.2, rate: Double = rate) -> [Float]
    {
        (0..<Int(seconds * rate)).map { index in
            let time = Double(index) / rate
            let waves = pitches.map { sin(2 * .pi * 440 * pow(2, Double($0 - 69) / 12) * time) }
            return Float(loudness * waves.reduce(0, +))
        }
    }

    private static let silence = [Float](repeating: 0, count: Int(rate / 2))

    @Test func everyPitchIsHeardAsItsTone() {
        for pitch in 49...94 {
            var detector = ToneDetector(sampleRate: Self.rate)
            #expect(detector.hear(Self.sound([pitch], seconds: 0.3)) == [pitch % 12], "pitch \(pitch)")
        }
    }

    @Test(arguments: [8000.0, 16_000, 44_100, 96_000])
    func theSampleRateDoesNotMatter(rate: Double) {
        var detector = ToneDetector(sampleRate: rate)
        #expect(detector.hear(Self.sound([69], seconds: 0.3, rate: rate)) == [9])
    }

    @Test func aChordLightsAllItsTones() {
        var detector = ToneDetector(sampleRate: Self.rate)
        #expect(detector.hear(Self.sound([72, 76, 79], seconds: 0.3)) == [0, 4, 7])
    }

    @Test func aFaintToneBesideALoudOneIsLeftOut() {
        let sound = zip(Self.sound([72], seconds: 0.3), Self.sound([79], seconds: 0.3, loudness: 0.04)).map { $0 + $1 }
        var detector = ToneDetector(sampleRate: Self.rate)
        #expect(detector.hear(sound) == [0])
    }

    @Test func aHeldToneStartsOnlyOnce() {
        var detector = ToneDetector(sampleRate: Self.rate)
        #expect(detector.hear(Self.sound([69], seconds: 1)) == [9])
        #expect(detector.hear(Self.sound([69], seconds: 1)).isEmpty)
    }

    @Test func aToneStartsAgainAfterAPause() {
        var detector = ToneDetector(sampleRate: Self.rate)
        _ = detector.hear(Self.sound([69], seconds: 1))
        #expect(detector.hear(Self.silence).isEmpty)
        #expect(detector.hear(Self.sound([69], seconds: 0.3)) == [9])
    }

    @Test func silenceAndNoiseTooFaintToHearHaveNoTones() {
        var detector = ToneDetector(sampleRate: Self.rate)
        #expect(detector.hear(Self.silence).isEmpty)
        #expect(detector.hear(Self.sound([69], seconds: 0.5, loudness: 0.0005)).isEmpty)
    }

    /// Samples normally stay between -1 and 1, but an app can play louder ones.
    @Test func aFarTooLoudSoundIsNoLouderThanAFullOne() {
        func heard(afterNoiseOf loudness: Float) -> Set<Int> {
            var detector = ToneDetector(sampleRate: Self.rate)
            _ = detector.hear((0..<4800).map { $0 % 7 < 3 ? loudness : -loudness })
            _ = detector.hear(Self.silence)
            return detector.hear(Self.sound([69], seconds: 0.3))
        }
        #expect(heard(afterNoiseOf: 1).contains(9))
        #expect(heard(afterNoiseOf: 1e30) == heard(afterNoiseOf: 1))
        #expect(heard(afterNoiseOf: .nan).contains(9))
    }

    /// Core Audio delivers a few hundred samples at a time.
    @Test func theSizeOfThePiecesDoesNotMatter() {
        let sound = Self.sound([64, 71], seconds: 0.4)
        var detector = ToneDetector(sampleRate: Self.rate)
        var heard: Set<Int> = []
        for start in stride(from: 0, to: sound.count, by: 509) {
            heard.formUnion(detector.hear(sound[start..<min(start + 509, sound.count)]))
        }
        #expect(heard == [4, 11])
    }
}
