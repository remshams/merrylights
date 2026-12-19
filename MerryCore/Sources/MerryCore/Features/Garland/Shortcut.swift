import Foundation

/// A key with modifier keys that the user holds anywhere in macOS, such as ⌃⌥⌘G.
public struct Shortcut: Codable, Equatable, Sendable {
    /// The modifier keys. The app turns them into the bits macOS wants.
    public struct Modifiers: OptionSet, Codable, Sendable {
        public let rawValue: Int

        public init(rawValue: Int) { self.rawValue = rawValue }

        public static let control = Modifiers(rawValue: 1 << 0)
        public static let option = Modifiers(rawValue: 1 << 1)
        public static let shift = Modifiers(rawValue: 1 << 2)
        public static let command = Modifiers(rawValue: 1 << 3)
    }

    /// The fade shortcut until the user records keys of their own.
    public static let defaultFade = Shortcut(checkedKeyCode: 5, key: "G", modifiers: [.control, .option, .command])

    /// The macOS virtual key code: the number of the key's place on the keyboard. Which letter it types depends on
    /// the layout.
    public let keyCode: Int
    /// What the key showed when the user recorded it, such as "G" or "Space". After a switch to another keyboard
    /// layout, the same key can type something else.
    public let key: String
    public let modifiers: Modifiers

    /// Nil without two of ⌃, ⌥ and ⌘. A hot key reaches no other app, and keys with one of them are in use
    /// everywhere: ⌥ types special characters, ⌃ sends control keys in the terminal, and ⌘ runs menu commands such
    /// as copy.
    public init?(keyCode: Int, key: String, modifiers: Modifiers) {
        let held = [Modifiers.control, .option, .command].filter { modifiers.contains($0) }
        guard held.count >= 2 else { return nil }
        self.init(checkedKeyCode: keyCode, key: key, modifiers: modifiers)
    }

    private init(checkedKeyCode keyCode: Int, key: String, modifiers: Modifiers) {
        self.keyCode = keyCode
        self.key = key
        self.modifiers = modifiers
    }

    /// The symbols as macOS menus show them, such as ⌃⌥⌘G.
    public var name: String {
        let symbols: [(Modifiers, String)] = [(.control, "⌃"), (.option, "⌥"), (.shift, "⇧"), (.command, "⌘")]
        return symbols.filter { modifiers.contains($0.0) }.map(\.1).joined() + key
    }
}
