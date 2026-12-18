import Foundation
import Testing

@testable import MerryCore

struct GarlandFadeTests {
    private struct Frame {
        var seconds: Double
        var isHeld: Bool
    }

    private static func frames(_ random: inout SeededRandom) -> [Frame] {
        (0..<random.int(1...40)).map { _ in
            Frame(seconds: random.pick([0, 0.05, random.double(-0.1...0.5)]), isHeld: random.bool())
        }
    }

    @Test func fadesOverItsDurationAndBack() {
        var fade = GarlandFade()
        #expect(fade.amount == 0)
        #expect(fade.opacity == 1)
        fade.advance(by: GarlandFade.duration / 2, isHeld: true)
        #expect(abs(fade.amount - 0.5) < 1e-9)
        #expect(abs(fade.opacity - (1 + GarlandFade.faintest) / 2) < 1e-9)
        fade.advance(by: GarlandFade.duration, isHeld: true)
        #expect(fade.amount == 1)
        #expect(abs(fade.opacity - GarlandFade.faintest) < 1e-9)
        fade.advance(by: GarlandFade.duration / 4, isHeld: false)
        #expect(abs(fade.amount - 0.75) < 1e-9)
        fade.advance(by: GarlandFade.duration, isHeld: false)
        #expect(fade.amount == 0)
    }

    @Test func aFrameBackInTimeChangesNothing() {
        var fade = GarlandFade()
        fade.advance(by: GarlandFade.duration / 2, isHeld: true)
        let before = fade
        fade.advance(by: -1, isHeld: true)
        #expect(fade == before)
        fade.advance(by: -1, isHeld: false)
        #expect(fade == before)
    }

    @Test func movesOnlyTowardWhatTheKeysSayAndStaysInRange() {
        forAll(seed: 11, Self.frames) { frames in
            var fade = GarlandFade()
            return frames.allSatisfy { frame in
                let before = fade.amount
                fade.advance(by: frame.seconds, isHeld: frame.isHeld)
                let isToward = frame.isHeld ? fade.amount >= before : fade.amount <= before
                return isToward && (0...1).contains(fade.amount)
            }
        }
    }
}
