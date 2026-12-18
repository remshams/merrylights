import AppKit
import MerryCore
import Testing

@testable import Merrylights

struct ShortcutRecorderTests {
    @Test func readsEachModifierFromAppKitFlags() {
        let pairs: [(NSEvent.ModifierFlags, Shortcut.Modifiers)] = [
            (.control, .control), (.option, .option), (.shift, .shift), (.command, .command),
        ]
        for (flag, modifier) in pairs {
            #expect(Shortcut.Modifiers(flag) == modifier)
        }
        #expect(Shortcut.Modifiers([.control, .option, .shift, .command]) == [.control, .option, .shift, .command])
        // Caps Lock and the function key don't count.
        #expect(Shortcut.Modifiers([.capsLock, .function, .command]) == .command)
    }
}
