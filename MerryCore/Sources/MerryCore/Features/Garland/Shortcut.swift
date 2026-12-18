import Foundation

/// A key with modifier keys that the user holds anywhere in macOS, such as ⌃⌥⌘G.
public struct Shortcut: Codable, Equatable, Sendable {
    /// The modifier keys, in the bits macOS uses for hot keys.
    public struct Modifiers: OptionSet, Codable, Hashable, Sendable {
        public let rawValue: Int

        public init(rawValue: Int) { self.rawValue = rawValue }

        public static let command = Modifiers(rawValue: 0x100)
        public static let shift = Modifiers(rawValue: 0x200)
        public static let option = Modifiers(rawValue: 0x800)
        public static let control = Modifiers(rawValue: 0x1000)
    }

    /// Holding ⌃⌥⌘G fades the garland until the user records keys of their own.
    public static let fadeGarland = Shortcut(checkedKeyCode: 5, key: "G", modifiers: [.control, .option, .command])

    /// The number of the key's place on the keyboard. Which letter it types depends on the layout.
    public let keyCode: Int
    /// What the key shows, such as "G" or "Space".
    public let key: String
    public let modifiers: Modifiers

    /// Nil without ⌃, ⌥ or ⌘. Shift alone only types capitals, so taking those keys would break typing.
    public init?(keyCode: Int, key: String, modifiers: Modifiers) {
        guard !modifiers.isDisjoint(with: [.control, .option, .command]) else { return nil }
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
