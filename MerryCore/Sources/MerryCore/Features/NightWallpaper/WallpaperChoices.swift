import Foundation

/// Which wallpaper macOS shows on each space and display, as macOS stores it in a property list.
///
/// A section of the list holds the choices for one place, such as a space. Its desktop and its screen saver either
/// have a choice each, or share a linked one. Only the parts that name a wallpaper matter here. Everything else, such
/// as the options of an aerial, is copied without looking at it.
struct WallpaperChoices {
    enum Failure: LocalizedError {
        case unknownFormat

        var errorDescription: String? {
            "This version of macOS stores the wallpaper in a way Merrylights doesn't know, so it left yours alone."
        }
    }

    private typealias Section = [String: Any]
    /// The sections that cover every space and display without a choice of its own.
    private static let general = ["AllSpacesAndDisplays", "SystemDefault"]

    private let root: [String: Any]

    init(_ data: Data) throws {
        guard let root = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
            // Without one of these, a space the user adds later would have no wallpaper to go back to.
            Self.general.contains(where: { (root[$0] as? Section)?["Type"] is String })
        else { throw Failure.unknownFormat }
        self.root = root
    }

    private init(root: [String: Any]) { self.root = root }

    func data() throws -> Data {
        try PropertyListSerialization.data(fromPropertyList: root, format: .binary, options: 0)
    }

    /// True when `provider` draws any desktop or screen saver.
    func shows(_ provider: String) -> Bool {
        var isShown = false
        _ = Self.mapSections(of: root, at: []) { section, _ in
            isShown = isShown || ["Desktop", "Idle", "Linked"].contains { Self.isChoice(section[$0], of: provider) }
            return section
        }
        return isShown
    }

    /// The same choices with `provider`, the bundle identifier of a wallpaper extension, on every desktop. A screen saver changes only where it is linked to the desktop.
    func showing(_ provider: String, at date: Date) throws -> WallpaperChoices {
        let options = try PropertyListSerialization.data(
            fromPropertyList: ["values": [String: Any]()], format: .binary, options: 0)
        let choice: [String: Any] = [
            "Content": [
                "Choices": [["Provider": provider, "Configuration": Data(), "Files": [Any]()] as [String: Any]],
                "EncodedOptionValues": options, "Shuffle": "$null",
            ] as [String: Any],
            "LastSet": date, "LastUse": date,
        ]
        return WallpaperChoices(
            root: Self.mapSections(of: root, at: []) { section, _ in
                var section = section
                for role in ["Desktop", "Linked"] where section[role] != nil { section[role] = choice }
                return section
            })
    }

    /// Puts back what `original` had wherever `provider` is shown now. A wallpaper the user chose in the meantime stays,
    /// and so does `provider` where the user had chosen it before. Returns nil when nothing is left to put back.
    func restoring(_ original: WallpaperChoices, insteadOf provider: String) -> WallpaperChoices? {
        var isChanged = false
        // A space that is new since then gets the wallpaper that covered all spaces.
        let fallback = Self.general.lazy.compactMap { original.root[$0] as? Section }.first ?? [:]
        var restored = Self.mapSections(of: root, at: []) { section, path in
            let old = original.section(at: path) ?? fallback
            if Self.isChoice(section["Linked"], of: provider) {
                guard !Self.isChoice(old["Linked"], of: provider) else { return section }
                isChanged = true
                return old
            }
            var section = section
            for role in ["Desktop", "Idle"] where Self.isChoice(section[role], of: provider) {
                let choice = old[role] ?? old["Linked"]
                guard !Self.isChoice(choice, of: provider) else { continue }
                isChanged = true
                section[role] = choice
            }
            return section
        }
        guard isChanged else { return nil }
        // A display that is unplugged right now gets its wallpaper back with the others.
        let displays = original.root["Displays"] as? [String: Any] ?? [:]
        if let current = restored["Displays"] as? [String: Any] {
            restored["Displays"] = current.merging(displays) { current, _ in current }
        }
        return WallpaperChoices(root: restored)
    }

    private func section(at path: [String]) -> Section? {
        path.reduce(root as [String: Any]?) { $0?[$1] as? [String: Any] }
    }

    private static func mapSections(
        of node: [String: Any], at path: [String], _ change: (Section, [String]) -> Section
    ) -> [String: Any] {
        if node["Type"] is String { return change(node, path) }
        return Dictionary(
            uniqueKeysWithValues: node.map { key, value in
                guard let child = value as? [String: Any] else { return (key, value) }
                return (key, mapSections(of: child, at: path + [key], change))
            })
    }

    private static func isChoice(_ value: Any?, of provider: String) -> Bool {
        let content = (value as? [String: Any])?["Content"] as? [String: Any]
        let choices = content?["Choices"] as? [[String: Any]] ?? []
        return choices.contains { $0["Provider"] as? String == provider }
    }
}
