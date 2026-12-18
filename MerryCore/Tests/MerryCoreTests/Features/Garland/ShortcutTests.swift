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
        #expect(Shortcut.defaultFade.name == "⌃⌥⌘G")
    }
}
