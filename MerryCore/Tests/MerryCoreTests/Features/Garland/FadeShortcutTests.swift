import Foundation
import Testing

@testable import MerryCore

struct ShortcutTests {
    @Test func needsControlOptionOrCommand() {
        #expect(Shortcut(keyCode: 5, key: "G", modifiers: []) == nil)
        #expect(Shortcut(keyCode: 5, key: "G", modifiers: .shift) == nil)
        for modifier: Shortcut.Modifiers in [.control, .option, .command] {
            #expect(Shortcut(keyCode: 5, key: "G", modifiers: modifier)?.modifiers == modifier)
            #expect(Shortcut(keyCode: 5, key: "G", modifiers: [modifier, .shift])?.modifiers == [modifier, .shift])
        }
    }

    @Test func keepsTheKey() throws {
        let shortcut = try #require(Shortcut(keyCode: 49, key: "Space", modifiers: .option))
        #expect(shortcut.keyCode == 49)
        #expect(shortcut.key == "Space")
    }

    @Test func namesTheModifiersInTheOrderOfMacOSMenus() throws {
        let every: Shortcut.Modifiers = [.command, .shift, .option, .control]
        #expect(try #require(Shortcut(keyCode: 5, key: "G", modifiers: every)).name == "⌃⌥⇧⌘G")
        #expect(try #require(Shortcut(keyCode: 49, key: "Space", modifiers: [.shift, .command])).name == "⇧⌘Space")
        #expect(Shortcut.fadeGarland.name == "⌃⌥⌘G")
    }
}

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
        fade.advance(by: GarlandFade.duration / 2, isHeld: true)
        #expect(abs(fade.amount - 0.5) < 1e-9)
        fade.advance(by: GarlandFade.duration, isHeld: true)
        #expect(fade.amount == 1)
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
