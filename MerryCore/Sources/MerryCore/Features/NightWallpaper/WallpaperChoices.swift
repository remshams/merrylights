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
    /// How the bundle identifiers of all wallpaper extensions of Merrylights start. Each build has its own extension,
    /// and any copy of the app can finish what another one left behind.
    static let nights = "dev.remshams.merrylights."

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

    /// True when the night is on any desktop or screen saver.
    var showsNight: Bool {
        var isShown = false
        _ = Self.mapSections(of: root, at: []) { section, _ in
            isShown = isShown || Self.showsNight(section)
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

    /// Puts back what `original` had wherever the night is shown now. A wallpaper the user chose in the meantime stays,
    /// and so does the night where `original` had it. Returns nil when nothing is left to put back.
    func restoring(_ original: WallpaperChoices) -> WallpaperChoices? {
        var isChanged = false
        // A space that is new since then gets the wallpaper that covered all spaces.
        let fallback = Self.general.lazy.compactMap { original.root[$0] as? Section }.first ?? [:]
        let restored = Self.mapSections(of: Self.withForgottenDisplays(root, from: original.root), at: []) {
            section, path in
            let old = original.section(at: path) ?? fallback
            if Self.isNight(section["Linked"]) {
                guard !Self.isNight(old["Linked"]) else { return section }
                isChanged = true
                return old
            }
            var section = section
            for role in ["Desktop", "Idle"] where Self.isNight(section[role]) {
                let choice = old[role] ?? old["Linked"]
                guard !Self.isNight(choice) else { continue }
                isChanged = true
                section[role] = choice
            }
            return section
        }
        guard isChanged else { return nil }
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

    /// The same list with the displays that only `original` has, in general and for each space, because macOS may forget
    /// one that is unplugged. They stay away where the user chose a new wallpaper for all displays.
    private static func withForgottenDisplays(_ root: [String: Any], from original: [String: Any]) -> [String: Any] {
        func add(to node: [String: Any], from old: Any?, unlessChosen covering: [String]) -> [String: Any] {
            let desktops = covering.compactMap { node[$0] as? Section }.compactMap { $0["Desktop"] ?? $0["Linked"] }
            guard desktops.allSatisfy(isNight), let displays = (old as? [String: Any])?["Displays"] as? [String: Any]
            else { return node }
            var node = node
            node["Displays"] = (node["Displays"] as? [String: Any] ?? [:]).merging(displays) { current, _ in current }
            return node
        }
        var root = add(to: root, from: original, unlessChosen: general)
        if let spaces = root["Spaces"] as? [String: Any] {
            let old = original["Spaces"] as? [String: Any]
            root["Spaces"] = spaces.reduce(into: spaces) { all, space in
                guard let node = space.value as? [String: Any] else { return }
                all[space.key] = add(to: node, from: old?[space.key], unlessChosen: ["Default"])
            }
        }
        return root
    }

    private static func showsNight(_ section: Section) -> Bool {
        ["Desktop", "Idle", "Linked"].contains { isNight(section[$0]) }
    }

    private static func isNight(_ value: Any?) -> Bool {
        let content = (value as? [String: Any])?["Content"] as? [String: Any]
        let choices = content?["Choices"] as? [[String: Any]] ?? []
        return choices.contains { ($0["Provider"] as? String)?.hasPrefix(nights) == true }
    }
}
