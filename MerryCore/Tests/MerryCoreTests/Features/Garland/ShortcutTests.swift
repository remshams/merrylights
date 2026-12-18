import Foundation
import Testing

@testable import MerryCore

struct ShortcutTests {
    @Test func needsTwoOfControlOptionAndCommand() {
        let inUse: [Shortcut.Modifiers] = [
            [], .shift, .option, .control, .command, [.option, .shift], [.control, .shift], [.command, .shift],
        ]
        for modifiers in inUse {
            #expect(Shortcut(keyCode: 5, key: "G", modifiers: modifiers) == nil, "\(modifiers)")
        }
        let free: [Shortcut.Modifiers] = [[.control, .option], [.control, .command], [.option, .command]]
        for modifiers in free {
            #expect(Shortcut(keyCode: 5, key: "G", modifiers: modifiers)?.modifiers == modifiers)
            let shifted = modifiers.union(.shift)
            #expect(Shortcut(keyCode: 5, key: "G", modifiers: shifted)?.modifiers == shifted)
        }
    }

    @Test func keepsTheKey() throws {
        let shortcut = try #require(Shortcut(keyCode: 49, key: "Space", modifiers: [.control, .option]))
        #expect(shortcut.keyCode == 49)
        #expect(shortcut.key == "Space")
    }

    @Test func namesTheModifiersInTheOrderOfMacOSMenus() throws {
        let every: Shortcut.Modifiers = [.command, .shift, .option, .control]
        #expect(try #require(Shortcut(keyCode: 5, key: "G", modifiers: every)).name == "⌃⌥⇧⌘G")
        #expect(
            try #require(Shortcut(keyCode: 49, key: "Space", modifiers: [.shift, .command, .option])).name == "⌥⇧⌘Space"
        )
        #expect(Shortcut.defaultFade.name == "⌃⌥⌘G")
    }
}
