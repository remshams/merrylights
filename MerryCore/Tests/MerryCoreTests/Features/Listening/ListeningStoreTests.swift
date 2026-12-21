import Testing

@testable import MerryCore

@MainActor
struct ListeningStoreTests {
    private let preferences = InMemoryPreferences()
    private let audio = FakeSystemAudio()

    private func makeStore() -> ListeningStore { ListeningStore(preferences: preferences, audio: audio) }

    /// A store that the user turned on and that heard a tone.
    private func makeListeningStore() -> ListeningStore {
        let store = makeStore()
        store.isOn = true
        store.update(isNeeded: true)
        audio.play([0], at: 0)
        return store
    }

    @Test func macOSIsNotAskedBeforeTheUserTurnsItOn() {
        let store = makeStore()
        #expect(!store.isOn)
        store.update(isNeeded: true)
        #expect(audio.starts == 0)
        store.isOn = true
        store.update(isNeeded: true)
        #expect(audio.starts == 1)
        store.update(isNeeded: true)
        #expect(audio.starts == 1)
    }

    /// Otherwise the question would come later, when the user turns on the lights.
    @Test func macOSIsAskedAtOnceEvenWhenNothingNeedsTheTones() {
        let store = makeStore()
        store.isOn = true
        store.update(isNeeded: false)
        #expect(audio.isListening)
        #expect(!store.hasHeard)
        audio.play([0], at: 0)
        #expect(store.hasHeard)
        store.update(isNeeded: false)
        #expect(!audio.isListening)
        store.update(isNeeded: true)
        #expect(audio.isListening)
    }

    @Test func theSwitchIsRememberedOnceSomethingWasHeard() {
        let store = makeStore()
        store.isOn = true
        store.update(isNeeded: true)
        #expect(!makeStore().isOn)
        audio.play([0], at: 0)
        #expect(makeStore().isOn)
        store.isOn = false
        #expect(!makeStore().isOn)
    }

    @Test func aLateToneDoesNotTurnItOnAgain() {
        let store = makeListeningStore()
        store.isOn = false
        audio.play([5], at: 1)
        #expect(!makeStore().isOn)
    }

    /// macOS would ask again, and that must not happen at launch.
    @Test func theSwitchIsOffAfterMacOSForgotThePermission() {
        _ = makeListeningStore()
        audio.stop()
        audio.permissionHolder = "an update"
        let store = makeStore()
        #expect(!store.isOn)
        store.update(isNeeded: true)
        #expect(!audio.isListening)
    }

    @Test func anAppWithoutAKnownPermissionStartsSwitchedOff() {
        audio.permissionHolder = ""
        #expect(!makeStore().isOn)
    }

    @Test func turningItOffStopsListening() {
        let store = makeListeningStore()
        #expect(audio.isListening)
        store.isOn = false
        store.update(isNeeded: true)
        #expect(!audio.isListening)
        #expect(store.notes(at: 0) == nil)
    }

    @Test func aFailureTurnsItOffUntilTheUserTriesAgain() {
        let store = makeStore()
        store.isOn = true
        store.update(isNeeded: true)
        #expect(!store.hasFailed)
        audio.fail()
        #expect(store.hasFailed)
        #expect(!store.isOn)
        store.update(isNeeded: true)
        #expect(audio.starts == 1)
        store.isOn = true
        #expect(!store.hasFailed)
        store.update(isNeeded: true)
        #expect(audio.starts == 2)
    }

    @Test func aToneGlowsAndIsForgotten() throws {
        let store = makeListeningStore()
        audio.play([9], at: 10)
        audio.play([4], at: 12)
        let notes = try #require(store.notes(at: 12)).sorted { $0.pitch < $1.pitch }
        #expect(notes.map(\.pitch) == [4, 9])
        #expect(notes.map(\.age) == [0, 2])
        #expect(store.notes(at: 10 + ToneLights.fade)?.map(\.pitch).contains(9) == true)
        #expect(store.notes(at: 10 + ToneLights.fade + 0.1)?.map(\.pitch) == [4])
    }

    /// The lights twinkle again when the notes are nil.
    @Test func theMusicIsOverAfterAWhileWithoutTones() {
        let store = makeStore()
        #expect(store.notes(at: 0) == nil)
        store.isOn = true
        store.update(isNeeded: true)
        audio.play([9], at: 10)
        #expect(store.notes(at: 10 + ListeningStore.patience - 0.1) != nil)
        #expect(store.notes(at: 10 + ListeningStore.patience) == nil)
    }

    private static func restlessMusic(_ random: inout SeededRandom) -> [Double] {
        var time = 1.0
        return (0..<40).map { _ in
            time += random.pick([0, 0.02, ToneLights.shortestRepeat, random.double(0...0.7)])
            return time
        }
    }

    /// Photosensitive users can have seizures above three flashes a second.
    @Test func noMusicStartsAToneMoreThanTwiceASecond() {
        let edges = [
            (0..<60).map { 1 + Double($0) / 50 },
            [1, 1 + ToneLights.shortestRepeat, 1 + 2 * ToneLights.shortestRepeat],
        ]
        forAll(seed: 3, edges: edges, Self.restlessMusic) { times in
            let store = makeListeningStore()
            var starts: [Double] = []
            for time in times {
                audio.play([5], at: time)
                guard let age = store.notes(at: time)?.first(where: { $0.pitch == 5 })?.age else { return false }
                if age == 0, starts.last != time { starts.append(time) }
            }
            return zip(starts, starts.dropFirst()).allSatisfy { $1 - $0 >= ToneLights.shortestRepeat }
        }
    }

    @Test func aToneThatRepeatsSlowlyEnoughFlashesEachTime() {
        let store = makeListeningStore()
        for time in [1, 1 + ToneLights.shortestRepeat] {
            audio.play([5], at: time)
            #expect(store.notes(at: time)?.first { $0.pitch == 5 }?.age == 0)
        }
    }
}
