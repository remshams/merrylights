import Foundation
import Testing

@testable import MerryCore

/// Photosensitive users can have seizures above three flashes a second. The lights follow the music box, other apps or
/// nothing, and the flashes of all three count. So do those of the garlands of both occasions.
@MainActor
struct FlashTests {
    enum Cue: Equatable {
        case tone(Int), carolStarts, carolSounds, carolPauses, carolRestarts, switchTurns, microphoneTurns
        case occasionTurns
    }

    typealias Event = (time: Double, cue: Cue)

    /// A season with lights that sing along with other apps.
    @MainActor
    private final class Stage {
        private let audio = FakeSystemAudio()
        private let player = FakePlayer()
        private let jukebox: JukeboxStore
        private let listening: ListeningStore
        private let season: Season
        private let occasions: OccasionStore

        init() {
            let preferences = InMemoryPreferences()
            jukebox = JukeboxStore(preferences: preferences, files: FakeSongFiles(), player: player, seed: 1)
            listening = ListeningStore(preferences: preferences, audio: audio)
            let occasions = OccasionStore(preferences: preferences)
            occasions.choice = .christmas
            self.occasions = occasions
            season = Season(
                garland: GarlandStore(
                    preferences: preferences, pictures: FakePictures(), occasions: occasions, now: .distantPast),
                snow: SnowStore(preferences: preferences),
                surprises: SurpriseStore(
                    preferences: preferences, occasions: occasions, now: .distantPast,
                    seed: 1),
                nightShow: NightShowStore(
                    preferences: preferences, occasions: occasions, now: .distantPast),
                jukebox: jukebox,
                twinkle: TwinkleStore(preferences: preferences), listening: listening)
            listening.isOn = true
        }

        func play(_ event: Event) {
            switch event.cue {
            case .tone(let tone): audio.play([tone], at: event.time)
            case .carolStarts: jukebox.start()
            case .carolSounds: if jukebox.isPlaying, player.position == nil { player.begin() }
            case .carolPauses: jukebox.pause()
            // The player keeps a rendered song, so it sounds again at once.
            case .carolRestarts:
                guard player.position != nil else { return }
                jukebox.seek(to: 0)
                player.begin()
            case .switchTurns: listening.isOn.toggle()
            case .microphoneTurns: audio.otherApps.useMicrophone.toggle()
            case .occasionTurns: occasions.choice = occasions.choice == .christmas ? .newYear : .christmas
            }
        }

        func tick(at time: Double) {
            let surroundings = Surroundings(idleSeconds: 0, pointerX: 0, isPointerAtGround: false, reducesMotion: false)
            _ = season.tick(now: Date(timeIntervalSinceReferenceDate: time), surroundings)
        }

        func notes(at time: Double) -> [SungNote]? {
            season.soundingNotes(at: time)?.map { SungNote(pitch: $0.pitch, age: $0.age) }
        }

        /// How bright a light is. The light at the same place of the other garland counts from another corner and has
        /// another color.
        func brightness(of light: Int, _ twinkle: Twinkle, at time: Double, notes: [SungNote]?) -> Double {
            let shift = occasions.choice == .christmas ? 0 : 1
            return season.takeoverBrightness(at: time)
                ?? twinkle.brightness(order: light + shift, of: 12 + shift, variant: shift, at: time, notes: notes)
        }

        func moveOn(by seconds: Double) { player.position = player.position.map { $0 + seconds } }
    }

    /// The times when each light gets visibly brighter, by a tenth of the full brightness.
    private func flashes(
        during events: [Event], _ twinkle: Twinkle = Twinkle(pattern: .singAlong, tempo: 1)
    ) -> [[Double]] {
        let stage = Stage()
        var coming = events[...]
        var lights = Array(repeating: (low: 1.0, high: 1.0, isRising: true, flashes: [Double]()), count: 12)
        for frame in 0..<Int(((events.last?.time ?? 0) + 5) * 60) {
            let time = Double(frame) / 60
            while let event = coming.first, event.time <= time {
                stage.play(event)
                coming.removeFirst()
            }
            if frame.isMultiple(of: 4) { stage.tick(at: time) }
            let notes = stage.notes(at: time)
            stage.moveOn(by: 1.0 / 60)
            for order in lights.indices {
                let level = stage.brightness(of: order, twinkle, at: time, notes: notes)
                lights[order].low = min(lights[order].low, level)
                lights[order].high = max(lights[order].high, level)
                if lights[order].isRising, level < lights[order].high - 0.1 {
                    lights[order].isRising = false
                    lights[order].low = level
                } else if !lights[order].isRising, level > lights[order].low + 0.1 {
                    lights[order].isRising = true
                    lights[order].high = level
                    lights[order].flashes.append(time)
                }
            }
        }
        return lights.map(\.flashes)
    }

    private static func restlessEvening(_ random: inout SeededRandom) -> [Event] {
        var time = 0.1
        return (0..<40).map { _ in
            time += random.pick([
                0.02, ToneLights.shortestRepeat, random.double(0...0.7), ListeningStore.patience + random.double(0...1),
            ])
            let tone = Cue.tone(random.pick([0, 5]))
            return (
                time,
                random.pick([
                    tone, tone, tone, .carolStarts, .carolSounds, .carolPauses, .carolRestarts, .switchTurns,
                    .microphoneTurns, .occasionTurns,
                ])
            )
        }
    }

    @Test func noLightFlashesMoreThanTwiceASecond() {
        let tones = (0..<200).map { (time: 0.1 + Double($0) / 50, cue: Cue.tone($0 % 12)) }
        let repeats = (0..<200).map { (time: 0.1 + Double($0) / 50, cue: Cue.tone(5)) }
        // Music that starts again right after the lights began to twinkle.
        let pause: [Event] = Array(tones.prefix(12)) + tones.map { (time: $0.time + 3.3, cue: $0.cue) }
        let handovers: [[Event]] = stride(from: 2.0, to: 3, by: 0.1).flatMap { time -> [[Event]] in
            let before: [Event] = tones.filter { $0.time < time }
            let after: [Event] = tones.map { (time: $0.time + time + 0.2, cue: $0.cue) }
            let starts: [Event] = [(time, .carolStarts), (time + 0.06, .carolSounds)]
            let turns: [Event] = [(time, .switchTurns)]
            let carol: [Event] = [(0.1, .carolStarts), (0.2, .carolSounds), (time, .carolPauses)]
            let again: [Event] = [(time + 0.1, .carolStarts), (time + 0.3, .carolSounds)]
            let restart: [Event] = [(0.1, .carolStarts), (0.2, .carolSounds), (time, .carolRestarts)]
            // The tap closes for a call and opens again right after it.
            let music: [Event] = after.map { (time: $0.time + ListeningStore.checkInterval, cue: $0.cue) }
            let call: [Event] = [(time, .microphoneTurns), (music[0].time, .microphoneTurns)] + music
            return [before + starts, before + turns, before + call, carol + after, carol + again, restart]
        }
        forAll(seed: 3, count: 40, edges: [tones, repeats, pause] + handovers, Self.restlessEvening) { events in
            isCalm(flashes(during: events), within: 0.95)
        }
    }

    /// At most two flashes in any second. `seconds` is a little shorter, because a flash counts only after the light
    /// gained a tenth of its brightness.
    private func isCalm(_ flashes: [[Double]], within seconds: Double) -> Bool {
        flashes.allSatisfy { times in zip(times, times.dropFirst(2)).allSatisfy { $1 - $0 > seconds } }
    }

    /// The occasion changes at midnight, or whenever the user picks another one, at any moment of the pattern. When the
    /// pattern goes on in the middle of a rise, that flash counts later than the others.
    @Test(arguments: TwinklePattern.allCases)
    func theGarlandOfAnotherOccasionAddsNoFlashes(pattern: TwinklePattern) {
        let edges = stride(from: 3.0, to: 5, by: 0.1).map { [$0] } + [[3, 3.1, 3.2, 3.3], [3, 4.2, 5.4, 6.6]]
        forAll(seed: 44, count: 20, edges: edges) { random in
            var time = 0.0
            return (0..<6).map { _ in
                time += random.double(0...2.5)
                return time
            }
        } holds: { times in
            let events: [Event] = times.map { ($0, .occasionTurns) }
            return isCalm(flashes(during: events, Twinkle(pattern: pattern, tempo: 1)), within: 0.9)
        }
    }

    /// Otherwise the rule above holds for lights that never flash.
    @Test func theLightsFlashWithTheTones() {
        let tones = (1..<10).map { (time: Double($0), cue: Cue.tone(5)) }
        #expect(flashes(during: tones).map(\.count).max() ?? 0 >= 8)
    }
}
