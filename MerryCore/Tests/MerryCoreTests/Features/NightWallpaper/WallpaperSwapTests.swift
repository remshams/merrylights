import Foundation
import Testing

@testable import MerryCore

/// A Mac whose files, agent and power can fail at any step. Its agent reads the file only when it starts, like the one of
/// macOS, so what it shows can differ from the file.
private final class FakeMac: WallpaperSystem {
    enum Trouble {
        /// The step throws once.
        case fails
        /// The program is gone: this step and all later ones throw.
        case dies
        /// The step works, but the agent saves the choices it had in memory over the file.
        case isOverwritten
    }
    struct Stopped: Error {}

    /// The file with the choices.
    var store: Data
    /// What the agent shows.
    private(set) var shown: Data
    var backup: Data?
    var troubles: [Int: Trouble] = [:]
    /// False when macOS doesn't start the extension.
    var showsExtension = true
    var isNightWanted = true
    /// How many times it looks until the extension is up.
    var delay = 0
    private(set) var step = 0
    private(set) var uses = 0
    private(set) var waited = 0.0
    private var looks = 0
    private var isDead = false

    init(_ store: Data) { (self.store, shown) = (store, store) }

    func reboot() {
        isDead = false
        troubles = [:]
    }

    /// Runs one step, or the trouble planned for it.
    private func take(_ work: () -> Void) throws {
        step += 1
        let trouble = troubles[step]
        if trouble == .dies { isDead = true }
        if isDead || trouble == .fails { throw Stopped() }
        work()
    }

    func readChoices() throws -> Data {
        try take {}
        return store
    }
    func useChoices(_ data: Data) throws {
        try take { store = data }
        uses += 1
        looks = 0
        // The restart of the agent is a step of its own.
        try take {}
        if troubles[step] == .isOverwritten { store = shown } else { shown = store }
    }
    func readBackup() throws -> Data? {
        try take {}
        return backup
    }
    func writeBackup(_ data: Data) throws { try take { backup = data } }
    func removeBackup() throws { try take { backup = nil } }
    var isNightShown: Bool {
        looks += 1
        return showsExtension && looks > delay && (try? WallpaperChoices(shown).showsNight) == true
    }
    func wait(seconds: Double) { waited += seconds }
    /// Two copies of the app on one Mac share it.
    var isLockTaken = false
    private(set) var hasLock = false
    func takeLock() -> Bool {
        hasLock = hasLock || !isLockTaken
        return hasLock
    }
    func dropLock() { hasLock = false }
}

struct WallpaperSwapTests {
    private static let ours = "\(WallpaperChoices.nights)test"

    private func list(_ providers: [String]) throws -> Data {
        func linked(_ provider: String) -> [String: Any] {
            ["Type": "linked", "Linked": ["Content": ["Choices": [["Provider": provider]]]]]
        }
        let displays = providers.dropFirst().enumerated().map { ("d\($0.offset)", linked($0.element)) }
        let root: [String: Any] = [
            "SystemDefault": linked(providers[0]), "Displays": Dictionary(uniqueKeysWithValues: displays),
        ]
        return try PropertyListSerialization.data(fromPropertyList: root, format: .binary, options: 0)
    }
    private func isSame(_ one: Data, _ other: Data) -> Bool {
        let lists = [one, other].map {
            try? PropertyListSerialization.propertyList(from: $0, format: nil) as? NSDictionary
        }
        return lists[0] != nil && lists[0] == lists[1]
    }
    private func swap(on mac: FakeMac) -> WallpaperSwap { WallpaperSwap(system: mac, provider: Self.ours) }

    @Test func showsTheNightAndBringsTheWallpaperBack() throws {
        let own = try list(["aerial", "photo"])
        let mac = FakeMac(own)
        try swap(on: mac).show()
        #expect(try WallpaperChoices(mac.store).showsNight)
        #expect(isSame(try #require(mac.backup), own))
        #expect(mac.waited == 0)
        try swap(on: mac).restore()
        #expect(isSame(mac.store, own))
        #expect(mac.backup == nil)
        #expect(mac.waited == WallpaperSwap.settling)
        // Nothing is saved, so there is nothing to do.
        let steps = mac.step
        try swap(on: mac).restore()
        #expect(mac.step == steps + 1)
        #expect(isSame(mac.store, own))
    }

    @Test func waitsForASlowExtension() throws {
        let mac = FakeMac(try list(["aerial"]))
        mac.delay = WallpaperSwap.looks - 1
        try swap(on: mac).show()
        #expect(mac.uses == 1)
        #expect(abs(mac.waited - Double(WallpaperSwap.looks - 1) * WallpaperSwap.pause) < 0.001)
    }

    @Test func triesAgainWhenTheAgentKeepsItsOldChoices() throws {
        let own = try list(["aerial"])
        let mac = FakeMac(own)
        // Reading the backup and the choices and writing the backup come first.
        mac.troubles = [5: .isOverwritten]
        try swap(on: mac).show()
        #expect(try WallpaperChoices(mac.store).showsNight)
        #expect(mac.uses == 2)
    }

    @Test func givesUpWhenMacOSDoesntShowTheNight() throws {
        let own = try list(["aerial"])
        let mac = FakeMac(own)
        mac.showsExtension = false
        #expect(throws: WallpaperSwap.Failure.notShown) { try swap(on: mac).show() }
        #expect(isSame(mac.store, own))
        #expect(mac.backup == nil)
        // Each attempt to show it, and one to restore.
        #expect(mac.uses == WallpaperSwap.attempts + 1)
    }

    /// Nobody waits for the night any more, so the user's wallpaper can come back at once.
    @Test func stopsWaitingWhenTheUserTurnsItOff() throws {
        let mac = FakeMac(try list(["aerial"]))
        mac.showsExtension = false
        mac.isNightWanted = false
        try swap(on: mac).show()
        #expect(mac.waited == 0)
        #expect(mac.uses == 1)
    }

    @Test func saysWhenMacOSDoesntTakeTheWallpaperBack() throws {
        let own = try list(["aerial"])
        let mac = FakeMac(own)
        try swap(on: mac).show()
        mac.troubles = Dictionary(uniqueKeysWithValues: (1...100).map { ($0, .isOverwritten) })
        #expect(throws: WallpaperSwap.Failure.notRestored) { try swap(on: mac).restore() }
        #expect(mac.backup != nil)
        // The next launch has more luck.
        mac.reboot()
        try swap(on: mac).restore()
        #expect(isSame(mac.store, own))
    }

    /// The last attempt can be the one that works.
    @Test func looksOnceMoreAfterTheLastAttempt() throws {
        let own = try list(["aerial"])
        let mac = FakeMac(own)
        try swap(on: mac).show()
        let start = mac.step
        // One step reads the backup. Each attempt then reads the choices, writes them and restarts the agent.
        mac.troubles = [start + 4: .isOverwritten, start + 7: .isOverwritten]
        try swap(on: mac).restore()
        #expect(isSame(mac.store, own))
        #expect(mac.backup == nil)
    }

    @Test func neverSavesTheNightOverABrokenBackup() throws {
        let mac = FakeMac(try list(["aerial"]))
        try swap(on: mac).show()
        let broken = Data("broken".utf8)
        mac.backup = broken
        #expect(throws: WallpaperSwap.Failure.backupLost) { try swap(on: mac).show() }
        #expect(mac.backup == broken)
        // Once the user has chosen a wallpaper, the broken backup is of no use.
        mac.store = try list(["photo"])
        try swap(on: mac).restore()
        #expect(mac.backup == nil)
        #expect(isSame(mac.store, try list(["photo"])))
        #expect(isSame(mac.shown, mac.store))
    }

    /// The file has the user's choices again, but the agent hasn't read them when the app dies.
    @Test func theFileAloneDoesntProveThatTheWallpaperIsBack() throws {
        let own = try list(["aerial"])
        for trouble in [FakeMac.Trouble.dies, .fails] {
            let mac = FakeMac(own)
            try swap(on: mac).show()
            // After the backup and the choices are read and the choices are written.
            mac.troubles = [mac.step + 4: trouble]
            if trouble == .dies {
                #expect(throws: FakeMac.Stopped.self) { try swap(on: mac).restore() }
                #expect(isSame(mac.store, own))
                #expect(mac.backup != nil)
                mac.reboot()
            }
            try swap(on: mac).restore()
            #expect(isSame(mac.shown, own))
            #expect(mac.backup == nil)
        }
    }

    /// Two builds have an extension each, and each is cut off once.
    @Test func anyCopyOfTheAppFinishesWhatAnotherLeftBehind() throws {
        let own = try list(["aerial", "photo"])
        let mac = FakeMac(own)
        try swap(on: mac).show()
        let other = WallpaperSwap(system: mac, provider: "\(WallpaperChoices.nights)other")
        try other.show()
        #expect(isSame(try #require(mac.backup), own))
        try swap(on: mac).restore()
        #expect(isSame(mac.shown, own))
        #expect(isSame(mac.store, own))
    }

    /// It would take the other copy's night for the user's own wallpaper.
    @Test func leavesTheWallpaperOfAnotherCopyAlone() throws {
        let mac = FakeMac(try list(["aerial"]))
        try swap(on: mac).show()
        #expect(mac.hasLock)
        let (night, steps) = (mac.store, mac.step)
        mac.dropLock()
        mac.isLockTaken = true
        #expect(throws: WallpaperSwap.Failure.isTaken) { try swap(on: mac).show() }
        try swap(on: mac).restore()
        #expect(mac.step == steps)
        #expect(mac.store == night)
    }

    /// Another copy can have its turn once the user's wallpaper is back, and after a failure.
    @Test func givesTheLockBack() throws {
        let mac = FakeMac(try list(["aerial"]))
        try swap(on: mac).show()
        try swap(on: mac).restore()
        #expect(!mac.hasLock)
        mac.showsExtension = false
        #expect(throws: WallpaperSwap.Failure.notShown) { try swap(on: mac).show() }
        #expect(!mac.hasLock)
        mac.backup = Data("broken".utf8)
        mac.troubles = [mac.step + 2: .fails]
        #expect(throws: FakeMac.Stopped.self) { try swap(on: mac).restore() }
        #expect(!mac.hasLock)
    }

    @Test func everyFailureSaysWhatToExpect() {
        expectDistinctWording(
            [WallpaperSwap.Failure.isTaken, .notShown, .notRestored, .backupLost].map(\.localizedDescription))
    }

    /// The promise that matters most: whatever fails, and wherever the program or the Mac dies, the next launch brings
    /// the user's wallpaper back.
    @Test func nothingLosesTheWallpaper() {
        typealias Plan = (providers: [String], troubles: [Int: FakeMac.Trouble], showsExtension: Bool)
        // Any two troubles at any two steps. One alone is among them, where both hit the same step.
        let steps = (1...20).flatMap { step in
            [FakeMac.Trouble.fails, .dies, .isOverwritten].map { (step, $0) }
        }
        let everyPair: [Plan] = steps.flatMap { first in
            steps.map { second in (["aerial", "photo"], Dictionary([first, second]) { first, _ in first }, true) }
        }
        forAll(seed: 37, count: 400, edges: everyPair) { random -> Plan in
            let providers = (0...random.int(0...3)).map { _ in random.pick(["aerial", "photo", "color"]) }
            let troubles = (0..<random.int(0...4)).map { _ in
                (random.int(1...22), random.pick([FakeMac.Trouble.fails, .dies, .isOverwritten]))
            }
            return (providers, Dictionary(troubles) { first, _ in first }, random.bool(0.8))
        } holds: { plan in
            guard let own = try? list(plan.providers) else { return false }
            let mac = FakeMac(own)
            mac.troubles = plan.troubles
            mac.showsExtension = plan.showsExtension
            try? swap(on: mac).show()
            try? swap(on: mac).restore()
            mac.reboot()
            guard (try? swap(on: mac).restore()) != nil else { return false }
            return isSame(mac.store, own) && isSame(mac.shown, own) && mac.backup == nil
        }
    }
}
