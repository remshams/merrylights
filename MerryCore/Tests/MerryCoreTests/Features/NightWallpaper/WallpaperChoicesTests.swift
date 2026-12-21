import Foundation
import Testing

@testable import MerryCore

struct WallpaperChoicesTests {
    private static let ours = "\(WallpaperChoices.nights)test"
    private let date = Date(timeIntervalSinceReferenceDate: 1000)

    private func choice(_ provider: String) -> [String: Any] {
        ["Content": ["Choices": [["Provider": provider, "Files": [Any]()] as [String: Any]], "Shuffle": provider]]
    }
    private func linked(_ provider: String) -> [String: Any] { ["Type": "linked", "Linked": choice(provider)] }
    private func individual(_ desktop: String, _ saver: String) -> [String: Any] {
        ["Type": "individual", "Desktop": choice(desktop), "Idle": choice(saver)]
    }

    private func choices(_ root: [String: Any]) throws -> WallpaperChoices {
        try WallpaperChoices(PropertyListSerialization.data(fromPropertyList: root, format: .xml, options: 0))
    }
    private func root(_ choices: WallpaperChoices) throws -> [String: Any] {
        try #require(PropertyListSerialization.propertyList(from: choices.data(), format: nil) as? [String: Any])
    }
    /// The list with the provider in place of each choice, for comparing who draws what.
    private func providers(_ node: [String: Any]) -> [String: Any] {
        node.mapValues { value in
            guard let child = value as? [String: Any] else { return value }
            let choices = (child["Content"] as? [String: Any])?["Choices"] as? [[String: Any]]
            return choices?.first?["Provider"] ?? providers(child)
        }
    }
    private func expect(_ choices: WallpaperChoices?, toBe expected: [String: Any]) throws {
        let found = try root(#require(choices))
        #expect(NSDictionary(dictionary: found).isEqual(to: expected), "\(found)")
    }
    private func provider(_ section: Any?, _ role: String) -> String? {
        let content = ((section as? [String: Any])?[role] as? [String: Any])?["Content"] as? [String: Any]
        return (content?["Choices"] as? [[String: Any]])?.first?["Provider"] as? String
    }

    /// A Mac with an aerial everywhere, a space with a photo and a display with a choice of its own.
    private var own: [String: Any] {
        [
            "AllSpacesAndDisplays": linked("aerial"), "SystemDefault": linked("default"),
            "Displays": ["screen": individual("photo", "clock")],
            "Spaces": [
                "space": ["Default": individual("color", "drift"), "Displays": [String: Any]()] as [String: Any]
            ],
            "Version": 7,
        ]
    }

    @Test func showsTheNightOnEveryDesktop() throws {
        let night = try choices(own).showing(Self.ours, at: date)
        let root = try root(night)
        #expect(provider(root["AllSpacesAndDisplays"], "Linked") == Self.ours)
        #expect(provider(root["SystemDefault"], "Linked") == Self.ours)
        let screen = (root["Displays"] as? [String: Any])?["screen"]
        #expect(provider(screen, "Desktop") == Self.ours)
        let space = ((root["Spaces"] as? [String: Any])?["space"] as? [String: Any])?["Default"]
        #expect(provider(space, "Desktop") == Self.ours)
        let slot = try #require((root["SystemDefault"] as? [String: Any])?["Linked"] as? [String: Any])
        #expect(slot["LastSet"] as? Date == date)
        #expect(slot["LastUse"] as? Date == date)
        let content = try #require(slot["Content"] as? [String: Any])
        #expect(content["Shuffle"] as? String == "$null")
        let options = try PropertyListSerialization.propertyList(
            from: #require(content["EncodedOptionValues"] as? Data), format: nil)
        #expect((options as? [String: [String: String]]) == ["values": [:]])
        let first = try #require((content["Choices"] as? [[String: Any]])?.first)
        #expect(first["Configuration"] as? Data == Data())
        #expect((first["Files"] as? [Any])?.isEmpty == true)
    }

    @Test func leavesAScreenSaverOfItsOwnAlone() throws {
        let root = try root(choices(own).showing(Self.ours, at: date))
        let screen = (root["Displays"] as? [String: Any])?["screen"]
        #expect(provider(screen, "Idle") == "clock")
        let saver: [String: Any] = ["Type": "idle", "Idle": choice("clock")]
        try expect(
            choices(["SystemDefault": saver]).showing(Self.ours, at: date), toBe: ["SystemDefault": saver])
    }

    /// The night, as someone sees it who picked it in System Settings on one display before turning the switch on.
    @Test func keepsTheNightWhereTheUserHadChosenIt() throws {
        let mixed: [String: Any] = [
            "SystemDefault": linked("photo"),
            "Displays": [
                "a": linked(Self.ours), "b": individual(Self.ours, "clock"), "c": individual("photo", Self.ours),
            ],
        ]
        let before = try choices(mixed)
        #expect(before.restoring(before) == nil)
        let after = try #require(before.showing(Self.ours, at: date).restoring(before))
        #expect(try NSDictionary(dictionary: providers(root(after))).isEqual(to: providers(mixed)))
        #expect(after.restoring(before) == nil)
    }

    @Test func keepsAWallpaperTheUserChoseMeanwhile() throws {
        let before = try choices(own)
        var now = try root(before.showing(Self.ours, at: date))
        now["Displays"] = ["screen": individual("new photo", "new clock")]
        var expected = own
        expected["Displays"] = ["screen": individual("new photo", "new clock")]
        try expect(choices(now).restoring(before), toBe: expected)
    }

    /// macOS may forget a display that isn't there. Its wallpaper still belongs to the user.
    @Test func aDisplayThatIsUnpluggedGetsItsWallpaperBackToo() throws {
        var own = own
        own["Spaces"] = ["space": ["Default": linked("color"), "Displays": ["screen": linked("drift")]]]
        let before = try choices(own)
        var now = try root(before.showing(Self.ours, at: date))
        now["Displays"] = nil
        now["Spaces"] = ["space": ["Default": linked(Self.ours)]]
        try expect(choices(now).restoring(before), toBe: own)
        // One that was plugged in meanwhile stays, and so does a space that has gone.
        now["Displays"] = ["other": linked("photo")]
        now["Spaces"] = [String: Any]()
        own["Displays"] = ["other": linked("photo"), "screen": individual("photo", "clock")]
        own["Spaces"] = [String: Any]()
        try expect(choices(now).restoring(before), toBe: own)
    }

    /// Its old wallpaper would hide the new one on that display.
    @Test func aDisplayStaysForgottenAfterANewChoiceForAllDisplays() throws {
        var own = own
        own["Spaces"] = ["space": ["Default": linked("color"), "Displays": ["screen": linked("drift")]]]
        let before = try choices(own)
        var now = try root(before.showing(Self.ours, at: date))
        now["AllSpacesAndDisplays"] = linked("new photo")
        now["Displays"] = [String: Any]()
        now["Spaces"] = ["space": ["Default": linked("new color"), "Displays": [String: Any]()]]
        let expected: [String: Any] = now.merging(["SystemDefault": linked("default")]) { _, new in new }
        try expect(choices(now).restoring(before), toBe: expected)
        // The new choice may be only for the desktop, while the night is still the screen saver.
        now["AllSpacesAndDisplays"] = individual("new photo", Self.ours)
        let displays = try root(#require(choices(now).restoring(before)))["Displays"] as? [String: Any]
        #expect(displays?.isEmpty == true)
    }

    @Test func knowsWhereTheNightShows() throws {
        let before = try choices(own)
        #expect(!before.showsNight)
        for section in [individual(Self.ours, "clock"), individual("photo", Self.ours), linked(Self.ours)] {
            #expect(try choices(["SystemDefault": linked("a"), "Displays": ["b": section]]).showsNight)
        }
        // The section that shows it isn't the last one.
        #expect(try choices(["SystemDefault": linked(Self.ours), "Other": linked("a")]).showsNight)
        #expect(try choices(["AllSpacesAndDisplays": linked(Self.ours), "Z": linked("a")]).showsNight)
    }

    @Test func keepsAScreenSaverTheUserChoseMeanwhile() throws {
        let before = try choices(["SystemDefault": linked("aerial")])
        let now = try choices(["SystemDefault": individual(Self.ours, "new clock")])
        try expect(
            now.restoring(before), toBe: ["SystemDefault": individual("aerial", "new clock")])
    }

    @Test func takesTheNightOffTheScreenSaverToo() throws {
        let before = try choices(["SystemDefault": individual("photo", "clock")])
        let now = try choices(["SystemDefault": individual("new photo", Self.ours)])
        try expect(
            now.restoring(before), toBe: ["SystemDefault": individual("new photo", "clock")])
    }

    @Test func aNewSpaceGetsTheWallpaperOfAllSpaces() throws {
        let before = try choices(own)
        var now = try root(before.showing(Self.ours, at: date))
        now["Spaces"] = ["new": ["Default": linked(Self.ours)]]
        var expected = own
        expected["Spaces"] = ["new": ["Default": linked("aerial")]]
        try expect(choices(now).restoring(before), toBe: expected)
        // Without a choice for all spaces, the default of the Mac counts.
        let plain = try choices(["SystemDefault": linked("default")])
        let added = try choices(["SystemDefault": linked(Self.ours), "Displays": ["new": linked(Self.ours)]])
        try expect(
            added.restoring(plain),
            toBe: ["SystemDefault": linked("default"), "Displays": ["new": linked("default")]])
    }

    // MARK: Rules for every Mac

    /// A section with any kind of choice, by one of a few providers.
    private func anySection(_ random: inout SeededRandom, of providers: [String]) -> [String: Any] {
        let (first, second) = (random.pick(providers), random.pick(providers))
        switch random.int(0...3) {
        case 0, 1: return linked(first)
        case 2: return individual(first, second)
        default: return ["Type": "idle", "Idle": choice(first)]
        }
    }

    /// Any number of displays and spaces, where a space can have displays of its own.
    private func anyRoot(_ random: inout SeededRandom, of providers: [String]) -> [String: Any] {
        func sections(_ random: inout SeededRandom) -> [String: Any] {
            Dictionary(
                uniqueKeysWithValues: (0..<random.int(0...3)).map { ("d\($0)", anySection(&random, of: providers)) })
        }
        var root: [String: Any] = ["Displays": sections(&random), "Version": random.int(1...9)]
        root["Spaces"] = Dictionary(
            uniqueKeysWithValues: (0..<random.int(0...3)).map { number -> (String, Any) in
                var space: [String: Any] = ["Displays": sections(&random)]
                if random.bool() { space["Default"] = anySection(&random, of: providers) }
                return ("s\(number)", space)
            })
        let general = random.pick([
            ["AllSpacesAndDisplays"], ["SystemDefault"], ["AllSpacesAndDisplays", "SystemDefault"],
        ])
        for name in general { root[name] = anySection(&random, of: providers) }
        return root
    }

    private static let theirs = ["aerial", "photo", "color", "drift"]

    /// The promise of the switch: nothing of the user's wallpaper gets lost, whatever they had.
    @Test func everyWallpaperComesBackAsItWas() {
        forAll(seed: 33, edges: [own]) {
            anyRoot(&$0, of: Self.theirs)
        } holds: { own in
            guard let before = try? choices(own), let night = try? before.showing(Self.ours, at: date),
                let after = try? root(night.restoring(before) ?? night)
            else { return false }
            return NSDictionary(dictionary: after).isEqual(to: own)
        }
    }

    /// `WallpaperSwap` asks again until nothing is left to restore, so one step must always be enough. The spaces and displays
    /// from before may be gone by then, and new ones there.
    @Test func theNightNeverStaysBehind() {
        forAll(seed: 34) { random in
            (before: anyRoot(&random, of: Self.theirs), now: anyRoot(&random, of: Self.theirs + [Self.ours]))
        } holds: { input in
            guard let before = try? choices(input.before), let now = try? choices(input.now),
                let after = try? root(now.restoring(before) ?? now)
            else { return false }
            return !"\(after)".contains(Self.ours)
        }
    }

    /// Someone can have chosen the night in System Settings for some places only. The others still come back.
    @Test func whoeverHadTheNightSomewhereGetsTheRestBack() {
        forAll(seed: 36) {
            anyRoot(&$0, of: Self.theirs + [Self.ours])
        } holds: { own in
            guard let before = try? choices(own), let night = try? before.showing(Self.ours, at: date) else {
                return false
            }
            let after = night.restoring(before) ?? night
            guard let root = try? root(after), after.restoring(before) == nil else {
                return false
            }
            return NSDictionary(dictionary: providers(root)).isEqual(to: providers(own))
        }
    }

    /// Whichever displays macOS forgets while they are unplugged.
    @Test func forgottenDisplaysComeBack() {
        forAll(seed: 38) { random in
            (own: anyRoot(&random, of: Self.theirs), forgotten: (0..<4).map { _ in random.bool() })
        } holds: { input in
            // A place where the night never showed says nothing about a new choice.
            var own = input.own
            for name in ["AllSpacesAndDisplays", "SystemDefault"] where own[name] != nil { own[name] = linked("photo") }
            own["Spaces"] = (own["Spaces"] as? [String: Any])?.mapValues { space -> Any in
                var space = space as? [String: Any] ?? [:]
                if space["Default"] != nil { space["Default"] = linked("photo") }
                return space
            }
            func forget(_ node: [String: Any]) -> [String: Any] {
                var node = node
                node["Displays"] = (node["Displays"] as? [String: Any])?.filter { display in
                    !(0..<4).contains { input.forgotten[$0] && display.key == "d\($0)" }
                }
                return node
            }
            guard let before = try? choices(own), var now = try? root(before.showing(Self.ours, at: date)) else {
                return false
            }
            now = forget(now)
            now["Spaces"] = (now["Spaces"] as? [String: Any])?.mapValues { forget($0 as? [String: Any] ?? [:]) }
            guard let after = try? root(choices(now).restoring(before) ?? before) else { return false }
            return NSDictionary(dictionary: after).isEqual(to: own)
        }
    }

    /// What the user chose while the night was up is theirs.
    @Test func nothingChangesWhereTheNightIsnt() {
        forAll(seed: 35) { random in
            (before: anyRoot(&random, of: Self.theirs), now: anyRoot(&random, of: Self.theirs))
        } holds: { input in
            guard let before = try? choices(input.before), let now = try? choices(input.now) else { return false }
            return now.restoring(before) == nil
        }
    }

    @Test func refusesAFormatItDoesntKnow() throws {
        for root: [String: Any] in [[:], ["SystemDefault": ["Linked": "?"]], ["Spaces": ["a": linked("photo")]]] {
            #expect(throws: WallpaperChoices.Failure.unknownFormat) { try choices(root) }
        }
        #expect(throws: WallpaperChoices.Failure.unknownFormat) {
            try WallpaperChoices(PropertyListSerialization.data(fromPropertyList: ["a"], format: .xml, options: 0))
        }
        #expect(WallpaperChoices.Failure.unknownFormat.errorDescription?.contains("left yours alone") == true)
    }
}
