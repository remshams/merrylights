import Foundation
import Testing

@testable import MerryCore

struct ShortcutTests {
    @Test func needsControlOrCommand() {
        for typing: Shortcut.Modifiers in [[], .shift, .option, [.option, .shift]] {
            #expect(Shortcut(keyCode: 5, key: "G", modifiers: typing) == nil)
        }
        for modifier: Shortcut.Modifiers in [.control, .command] {
            #expect(Shortcut(keyCode: 5, key: "G", modifiers: modifier)?.modifiers == modifier)
            #expect(Shortcut(keyCode: 5, key: "G", modifiers: [modifier, .shift])?.modifiers == [modifier, .shift])
        }
    }

    @Test func keepsTheKey() throws {
        let shortcut = try #require(Shortcut(keyCode: 49, key: "Space", modifiers: .control))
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
