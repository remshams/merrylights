import Testing

@testable import MerryCore

@MainActor
struct NightWallpaperStoreTests {
    private final class Keeper: WallpaperKeeper {
        var calls: [String] = []
        var fail: ((String) -> Void)?
        var looks: [NightWallpaperLook] = []

        func hold(onFailure: @escaping @MainActor (String) -> Void) {
            calls.append("hold")
            fail = onFailure
        }
        func release(onFailure: @escaping @MainActor (String) -> Void) {
            calls.append("release")
            fail = onFailure
        }
        func releaseAndWait() { calls.append("release and wait") }
        func wear(_ look: NightWallpaperLook) { looks.append(look) }
    }

    private let preferences = InMemoryPreferences()
    private let keeper = Keeper()

    private func store() -> NightWallpaperStore { NightWallpaperStore(preferences: preferences, keeper: keeper) }

    @Test func leavesTheWallpaperAloneUntilTheUserAsks() {
        let store = store()
        store.start()
        #expect(!store.isOn)
        #expect(!keeper.calls.contains("hold"))
    }

    /// The app crashed, or the Mac lost power.
    @Test func looksAtLaunchForAWallpaperThatIsntBack() {
        let store = store()
        store.start()
        #expect(keeper.calls == ["release"])
        keeper.fail?("Still not back")
        #expect(store.problem == "Still not back")
    }

    @Test func aFailureAfterSwitchingOffIsShownToo() {
        let store = store()
        store.isOn = true
        store.isOn = false
        keeper.fail?("Not back")
        #expect(!store.isOn)
        #expect(store.problem == "Not back")
    }

    @Test func theSwitchHoldsAndReleasesTheWallpaper() {
        let store = store()
        store.isOn = true
        #expect(store.isOn)
        store.isOn = true
        #expect(keeper.calls == ["hold"])
        store.isOn = false
        #expect(!store.isOn)
        #expect(keeper.calls == ["hold", "release"])
    }

    @Test func holdsTheWallpaperAgainAtTheNextLaunch() {
        store().isOn = true
        keeper.calls = []
        let next = store()
        #expect(next.isOn)
        #expect(keeper.calls.isEmpty)
        next.start()
        #expect(keeper.calls == ["hold"])
    }

    /// The night comes on again at the next launch.
    @Test func quittingLeavesTheSwitchOn() {
        let store = store()
        store.isOn = true
        store.stop()
        #expect(keeper.calls == ["hold", "release and wait"])
        #expect(self.store().isOn)
    }

    @Test func aFailureTurnsTheSwitchOffAndSaysWhy() {
        let store = store()
        store.isOn = true
        keeper.fail?("No luck")
        #expect(!store.isOn)
        #expect(store.problem == "No luck")
        #expect(!self.store().isOn)
        store.isOn = true
        #expect(store.problem == nil)
    }

    @Test func onlyAWallpaperThatShowsGetsTheLook() {
        let store = store()
        store.wear(NightWallpaperLook(greeting: "Early"))
        store.isOn = true
        store.wear(NightWallpaperLook(greeting: "Ho ho ho"))
        store.isOn = false
        store.wear(NightWallpaperLook(greeting: "Late"))
        #expect(keeper.looks.map(\.greeting) == ["Ho ho ho"])
    }

    /// Whatever the user and macOS do, the switch tells whether the wallpaper is held, also after a relaunch.
    @Test func theSwitchAlwaysMatchesTheWallpaper() {
        enum Event { case on, off, failure, relaunch }
        forAll(seed: 31) { random in
            (0..<random.int(1...12)).map { _ in random.pick([Event.on, .off, .failure, .relaunch]) }
        } holds: { events in
            let preferences = InMemoryPreferences()
            var keeper = Keeper()
            var store = NightWallpaperStore(preferences: preferences, keeper: keeper)
            return events.allSatisfy { event in
                switch event {
                case .on: store.isOn = true
                case .off: store.isOn = false
                case .failure:
                    // Only a wallpaper that is held can fail.
                    if keeper.calls.last == "hold" {
                        keeper.fail?("No luck")
                        keeper.calls.append("failed")
                    }
                case .relaunch:
                    keeper = Keeper()
                    store = NightWallpaperStore(preferences: preferences, keeper: keeper)
                    store.start()
                }
                return store.isOn == (keeper.calls.last == "hold")
            }
        }
    }

    @Test func isMissingInAnAppThatCantChangeTheWallpaper() {
        #expect(store().isAvailable)
        #expect(!NightWallpaperStore(preferences: preferences, keeper: nil).isAvailable)
    }
}
