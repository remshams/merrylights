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
        audio.play([0], at: 0)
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

    /// Core Audio can fail for a moment, for example without an output device.
    @Test func aFailureShowsUntilSomethingIsHeard() {
        let store = makeListeningStore()
        audio.fail()
        #expect(store.hasFailed)
        #expect(store.isOn)
        #expect(makeStore().isOn)
        audio.play([5], at: 2)
        #expect(!store.hasFailed)
    }

    @Test func turningItOffAndOnTriesAgainAfterAFailure() {
        let store = makeListeningStore()
        audio.fail()
        store.isOn = false
        #expect(!store.hasFailed)
        store.update(isNeeded: true)
        store.isOn = true
        store.update(isNeeded: true)
        #expect(audio.starts == 2)
    }

    /// The tap would hear the music box as well, and let the Mac sleep during a carol.
    @Test func macOSIsAskedDuringACarolAndThenTheMusicBoxIsLeftAlone() {
        let store = makeStore()
        var isMusicBoxPlaying = true
        store.isMusicBoxPlaying = { isMusicBoxPlaying }
        store.isOn = true
        store.update(isNeeded: false)
        #expect(audio.isListening)
        store.update(isNeeded: false)
        #expect(!audio.isListening)
        isMusicBoxPlaying = false
        store.update(isNeeded: false)
        #expect(audio.isListening)
        audio.play([5], at: 1)
        #expect(makeStore().isOn)
    }

    /// The tap runs during a carol until the next update stops it, also when the carol starts after the switch.
    @Test func theMusicBoxDoesNotProveThePermission() {
        for startsFirst in [true, false] {
            let store = makeStore()
            var isMusicBoxPlaying = startsFirst
            store.isMusicBoxPlaying = { isMusicBoxPlaying }
            store.isOn = true
            store.update(isNeeded: true)
            isMusicBoxPlaying = true
            audio.play([5], at: 0)
            #expect(!makeStore().isOn)
            #expect(store.notes(at: 0) == nil)
            isMusicBoxPlaying = false
            audio.play([5], at: 1)
            #expect(makeStore().isOn)
            store.isOn = false
            store.update(isNeeded: true)
        }
    }

    @Test func turningItOnAgainAsksAgainDuringACarol() {
        let store = makeStore()
        store.isMusicBoxPlaying = { true }
        for _ in 0..<2 {
            store.isOn = true
            store.update(isNeeded: false)
            store.update(isNeeded: false)
            store.isOn = false
            store.update(isNeeded: false)
        }
        #expect(audio.starts == 2)
    }

    @Test func aToneGlowsAndIsForgotten() throws {
        let store = makeListeningStore()
        audio.play([9], at: 2)
        audio.play([4], at: 4)
        let notes = try #require(store.notes(at: 4)).sorted { $0.pitch < $1.pitch }
        #expect(notes.map(\.pitch) == [4, 9])
        #expect(notes.map(\.age) == [0, 2])
        #expect(store.notes(at: 2 + ToneLights.fade)?.map(\.pitch).contains(9) == true)
        #expect(store.notes(at: 2 + ToneLights.fade + 0.1)?.map(\.pitch) == [4])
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

    @Test func aToneThatRepeatsTooFastDoesNotFlash() {
        let store = makeListeningStore()
        audio.play([5], at: 1)
        audio.play([5], at: 1 + ToneLights.shortestRepeat - 0.1)
        #expect(store.notes(at: 1.5)?.first { $0.pitch == 5 }?.age == 0.5)
    }

    @Test func aToneThatRepeatsSlowlyEnoughFlashesEachTime() {
        let store = makeListeningStore()
        for time in [1, 1 + ToneLights.shortestRepeat] {
            audio.play([5], at: time)
            #expect(store.notes(at: time)?.first { $0.pitch == 5 }?.age == 0)
        }
    }
}
