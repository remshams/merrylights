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

    /// The tap hears the music box as well.
    @Test func theMusicBoxDoesNotProveThePermission() {
        let store = makeStore()
        store.isOn = true
        store.update(isNeeded: false, isMusicBoxPlaying: true)
        #expect(audio.isListening)
        audio.play([5], at: 0)
        #expect(!makeStore().isOn)
        store.update(isNeeded: true)
        audio.play([5], at: 1)
        #expect(makeStore().isOn)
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
        audio.play([9], at: 10 + ListeningStore.patience)
        #expect(store.notes(at: 10 + ListeningStore.patience)?.isEmpty == true)
    }

    @Test func theLightsRestWhenMusicStarts() {
        let store = makeListeningStore()
        #expect(store.notes(at: 0)?.isEmpty == true)
        audio.play([5], at: ListeningStore.settling - 0.1)
        #expect(store.notes(at: ListeningStore.settling)?.isEmpty == true)
        audio.play([5], at: ListeningStore.settling)
        #expect(store.notes(at: ListeningStore.settling)?.map(\.pitch) == [5])
    }

    /// Tones with pauses, so the music ends and starts again.
    private static func restlessMusic(_ random: inout SeededRandom) -> [Tone] {
        var time = 0.0
        return (0..<30).map { _ in
            time += random.pick([
                0.02, ToneLights.shortestRepeat, random.double(0...0.7), ListeningStore.patience + random.double(0...1),
            ])
            return Tone(pitch: random.pick([0, 5]), time: time)
        }
    }

    struct Tone {
        let pitch: Int
        let time: Double
    }

    /// The times when a light gets visibly brighter, by a tenth of the full brightness.
    private func flashes(of order: Int, hearing tones: [Tone]) -> [Double] {
        let store = makeListeningStore()
        defer { audio.stop() }
        let twinkle = Twinkle(pattern: .singAlong, tempo: 1)
        var coming = tones[...]
        var flashes: [Double] = []
        var (low, high, isRising) = (1.0, 1.0, true)
        for frame in 0..<Int(((tones.last?.time ?? 0) + 5) * 60) {
            let time = Double(frame) / 60
            while let tone = coming.first, tone.time <= time {
                audio.play([tone.pitch], at: tone.time)
                coming.removeFirst()
            }
            let notes = store.notes(at: time)?.map { SungNote(pitch: $0.pitch, age: $0.age) }
            let level = twinkle.brightness(order: order, of: 12, variant: 0, at: time, notes: notes)
            if isRising {
                high = max(high, level)
                if level < high - 0.1 { (isRising, low) = (false, level) }
            } else {
                low = min(low, level)
                if level > low + 0.1 {
                    (isRising, high) = (true, level)
                    flashes.append(time)
                }
            }
        }
        return flashes
    }

    /// Photosensitive users can have seizures above three flashes a second. The lights also twinkle between two songs,
    /// and that counts too.
    @Test func noLightFlashesMoreThanTwiceASecond() {
        // Constant repeats, and music that starts again right after the lights began to twinkle.
        let edges: [[Tone]] = [
            (0..<200).map { Tone(pitch: 5, time: Double($0) / 50) },
            [Tone(pitch: 0, time: 0)] + (0..<40).map { Tone(pitch: $0 % 2 * 5, time: 3.1 + Double($0) / 20) },
        ]
        forAll(seed: 3, count: 40, edges: edges, Self.restlessMusic) { tones in
            (0..<12).allSatisfy { order in
                let flashes = flashes(of: order, hearing: tones)
                return zip(flashes, flashes.dropFirst(2)).allSatisfy { $1 - $0 > 0.95 }
            }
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
