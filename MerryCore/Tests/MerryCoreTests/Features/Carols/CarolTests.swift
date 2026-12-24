import Foundation
import Testing

@testable import MerryCore

struct CarolTests {
    @Test(arguments: Carol.ID.allCases)
    func melodyAndChordsHaveTheSameLength(id: Carol.ID) throws {
        let carol = Carol.named(id)
        let melody = try #require(CarolNotation.melody(carol.melody))
        let chords = try #require(CarolNotation.chords(carol.chords))
        #expect(carol.id == id)
        #expect(melody.reduce(0) { $0 + $1.beats } == chords.reduce(0) { $0 + $1.beats })
        #expect(melody.compactMap(\.pitch).allSatisfy { (57...86).contains($0) })
    }

    /// A wrong note in the transcription mostly shows up as a clash with the chord under it.
    @Test(arguments: Carol.ID.allCases)
    func longNotesFitTheirChord(id: Carol.ID) throws {
        let carol = Carol.named(id)
        let melody = try #require(CarolNotation.melody(carol.melody))
        let chords = try #require(CarolNotation.chords(carol.chords))
        var time = 0.0
        var clashes = 0
        var held = 0
        for tone in melody {
            var start = 0.0
            let chord = chords.first { chord in
                defer { start += chord.beats }
                return time < start + chord.beats
            }
            if let pitch = tone.pitch, tone.beats >= 2, let chord, !chord.tones.isEmpty {
                held += 1
                if !chord.tones.contains(where: { $0 % 12 == pitch % 12 }) { clashes += 1 }
            }
            time += tone.beats
        }
        #expect(Double(clashes) <= Double(held) * 0.2, "\(clashes) of \(held) held notes clash")
    }

    @Test func notationRejectsTypos() {
        #expect(CarolNotation.melody("H4:1") == nil)
        #expect(CarolNotation.melody("C4") == nil)
        #expect(CarolNotation.melody("C#5:.5 | Bb4:2 R:1")?.map(\.pitch) == [73, 70, nil])
        #expect(CarolNotation.chords("Am:2 N:1")?.map(\.tones) == [[9, 12, 16], []])
    }

    @Test func aChordRollsUnderTheTune() {
        let carol = Carol(
            id: .jingleBells, title: "", origin: "", beatsPerMinute: 60, melody: "C4:4", chords: "C:4")
        let accompaniment = carol.score.notes.filter { !$0.isMelody }.prefix(4)
        #expect(accompaniment.map(\.start) == [0, 1, 2, 3])
        #expect(accompaniment.map(\.pitch) == [48, 67, 64, 67])
    }

    @Test func soundingNotesAreTheRecentMelody() {
        let score = Score(notes: [
            .init(pitch: 60, start: 0, length: 1, loudness: 1, isMelody: true),
            .init(pitch: 62, start: 3, length: 1, loudness: 1, isMelody: true),
            .init(pitch: 40, start: 3, length: 1, loudness: 1, isMelody: false),
            .init(pitch: 64, start: 4, length: 1, loudness: 1, isMelody: true),
        ])
        #expect(score.sounding(at: 3.5).map(\.pitch) == [62])
        #expect(score.sounding(at: 4.5).map(\.pitch) == [64, 62])
        #expect(score.sounding(at: -1).isEmpty)
        #expect(score.duration == 5)
    }

    /// Notes on a grid of quarter seconds, so many start together.
    private static func gridTune(_ random: inout SeededRandom) -> [Score.Note] {
        (0..<random.int(0...40)).map { _ in
            Score.Note(
                pitch: random.int(55...80), start: Double(random.int(0...40)) / 4, length: 0.25, loudness: 1,
                isMelody: random.bool(0.8))
        }
    }

    /// `sounding` searches the cues, because a MIDI file can hold thousands. It must find what a plain filter finds.
    @Test func soundingNotesMatchAPlainSearch() {
        forAll(
            seed: 3, edges: [[], [Score.Note(pitch: 60, start: 0, length: 1, loudness: 1, isMelody: true)]],
            Self.gridTune
        ) { tune in
            let score = Score(notes: tune)
            let probes = score.cues.flatMap { [$0.start - 0.01, $0.start, $0.start + ToneLights.fade] }
            return ([-1, score.duration + ToneLights.fade] + probes).allSatisfy { time in
                let glowing = score.cues.filter { $0.start <= time && time - $0.start <= ToneLights.fade }
                return score.sounding(at: time) == glowing.reversed()
            }
        }
    }
}

struct MusicBoxTests {
    /// Goertzel: how strong one frequency is in the samples.
    private func strength(of frequency: Double, in samples: [Float], sampleRate: Double) -> Double {
        let turn = 2 * cos(2 * .pi * frequency / sampleRate)
        var before = 0.0
        var last = 0.0
        for sample in samples { (before, last) = (last, Double(sample) + turn * last - before) }
        return before * before + last * last - turn * before * last
    }

    private func sound(_ instrument: Instrument, _ notes: [Score.Note]) throws -> MusicBox.Sound {
        try MusicBox(instrument: instrument, sampleRate: 16_000).play(Score(notes: notes))
    }

    @Test(arguments: Instrument.allCases)
    func everyInstrumentPlaysInTune(instrument: Instrument) throws {
        let sound = try sound(instrument, [.init(pitch: 69, start: 0, length: 1, loudness: 0.8, isMelody: true)])
        let samples = Array(sound.left.prefix(16_000))
        let right = strength(of: 440, in: samples, sampleRate: 16_000)
        #expect(right > 20 * strength(of: 415.3, in: samples, sampleRate: 16_000))
        #expect(right > 20 * strength(of: 466.2, in: samples, sampleRate: 16_000))
    }

    @Test func aLoudChordDoesNotClip() throws {
        let notes = (0..<30).map { Score.Note(pitch: 50 + $0, start: 0, length: 1, loudness: 1, isMelody: true) }
        let sound = try sound(.handbells, notes)
        #expect((sound.left + sound.right).allSatisfy { abs($0) <= 0.91 })
    }

    @Test func notesStartOnTime() throws {
        let sound = try sound(.musicBox, [.init(pitch: 72, start: 0.5, length: 1, loudness: 0.8, isMelody: true)])
        let first = try #require(sound.left.firstIndex { abs($0) > 0.01 })
        #expect(abs(Double(first) / 16_000 - 0.5) < 0.005)
        #expect(sound.left.last == 0)
    }

    @Test func aCancelledSongStopsRendering() async {
        let score = Carol.named(.jingleBells).score
        let task = Task.detached {
            while !Task.isCancelled { await Task.yield() }
            return try MusicBox(instrument: .musicBox).play(score)
        }
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
    }
}

struct MidiFileTests {
    @Test func readsNotesTempoAndRunningStatus() throws {
        let track: [UInt8] = [
            0x00, 0xFF, 0x51, 0x03, 0x0F, 0x42, 0x40,  // 60 beats a minute
            0x00, 0x90, 60, 100,
            0x83, 0x60, 60, 0,  // running status, velocity 0 ends the note after 480 ticks
            0x00, 64, 127,
            0x83, 0x60, 0x80, 64, 0,
        ]
        let score = try MidiFile.score(from: midi(track + endOfTrack))
        #expect(score.notes.map(\.pitch) == [60, 64])
        #expect(score.notes.map(\.start) == [0, 1])
        #expect(score.notes.map(\.length) == [1, 1])
    }

    @Test func aNoteEndsWhenItsKeyIsStruckAgain() throws {
        let track: [UInt8] = [0x00, 0x90, 60, 100, 0x83, 0x60, 60, 100, 0x83, 0x60, 60, 0]
        let score = try MidiFile.score(from: midi(track + endOfTrack))
        #expect(score.notes.map(\.start) == [0, 0.5])
        #expect(score.notes.map(\.length) == [0.5, 0.5])
    }

    @Test func aNoteNobodyEndsLastsAsLongAsTheSong() throws {
        let track: [UInt8] = [0x00, 0x90, 60, 100, 0x00, 64, 100, 0x83, 0x60, 64, 0]
        let score = try MidiFile.score(from: midi(track + endOfTrack))
        #expect(score.notes.map(\.pitch) == [60, 64])
        #expect(score.notes.map(\.length) == [0.5, 0.5])
    }

    @Test func skipsWhatItDoesNotKnow() throws {
        let systemExclusive: [UInt8] = [0x00, 0xF0, 0x02, 0x01, 0xF7]
        let note: [UInt8] = [0x00, 0x90, 60, 100, 0x83, 0x60, 60, 0]
        var longHeader = midi(systemExclusive + note + endOfTrack)
        longHeader[7] = 8
        longHeader.insert(contentsOf: [1, 2], at: 14)
        #expect(try MidiFile.score(from: longHeader).notes.map(\.pitch) == [60])
    }

    @Test func aHeaderThatIsTooShortIsNotMidi() {
        var file = midi(endOfTrack)
        file[7] = 5
        #expect(throws: MidiFile.Failure.notMidi) { try MidiFile.score(from: file) }
    }

    @Test func leavesOutDrums() {
        let track: [UInt8] = [0x00, 0x99, 36, 100, 0x10, 0x89, 36, 0]
        #expect(throws: MidiFile.Failure.noNotes) { try MidiFile.score(from: midi(track + endOfTrack)) }
    }

    @Test func rejectsOtherFiles() {
        #expect(throws: MidiFile.Failure.notMidi) { try MidiFile.score(from: Data("Dear Santa".utf8)) }
        #expect(throws: MidiFile.Failure.notMidi) { try MidiFile.score(from: Data()) }
    }

    @Test func everyTruncationFailsInsteadOfCrashing() {
        let track: [UInt8] = [0x00, 0x90, 60, 100, 0x83, 0x60, 0x80, 60, 0]
        let whole = midi(track + endOfTrack)
        for length in 0..<whole.count - 1 {
            #expect(throws: MidiFile.Failure.self) { try MidiFile.score(from: whole.prefix(length)) }
        }
    }

    /// A file with tempo, running status, a message of the synthesizer's own and a drum.
    private static let wellFormed = midi(
        [
            0x00, 0xFF, 0x51, 0x03, 0x0F, 0x42, 0x40, 0x00, 0xF0, 0x02, 0x01, 0xF7, 0x00, 0x90, 60, 100, 0x83, 0x60,
            64, 90, 0x10, 0x99, 36, 100, 0x83, 0x60, 0x80, 60, 0, 0x00, 64, 0,
        ] + endOfTrack)

    /// A note that ends on the tick it starts.
    private static let instant = midi([0x00, 0x90, 60, 100, 0x00, 0x80, 60, 0] + endOfTrack)

    /// A key with the top bit set, which no keyboard has.
    private static let keyPast127 = midi([0x00, 0x90, 200, 100, 0x10, 0x80, 200, 0] + endOfTrack)

    /// A damaged file is refused or read. It never crashes the app or gives a note that can't play.
    @Test func damagedFilesFailOrGivePlayableNotes() {
        forAll(seed: 4, count: 300, edges: [Self.wellFormed, Self.instant, Self.keyPast127]) { random in
            var file = Self.wellFormed
            for _ in 0..<random.int(1...4) {
                file[random.int(4...file.count - 1)] = random.pick([
                    0x00, 0x7F, 0x80, 0xF0, 0xFF, UInt8(random.int(0...255)),
                ])
            }
            return file
        } holds: { file in
            guard let score = try? MidiFile.score(from: file) else { return true }
            return !score.notes.isEmpty
                && score.notes.allSatisfy {
                    $0.start >= 0 && $0.length > 0 && ($0.start + $0.length).isFinite && (0...127).contains($0.pitch)
                        && (0...1).contains($0.loudness)
                }
        }
    }

    @Test func aFileWithoutTicksPerBeatIsDamage() {
        #expect(throws: MidiFile.Failure.damaged) { try MidiFile.score(from: midi(endOfTrack, division: 0)) }
    }

    @Test func aDataByteWithoutAStatusIsDamage() {
        #expect(throws: MidiFile.Failure.damaged) { try MidiFile.score(from: midi([0x00, 60, 100] + endOfTrack)) }
    }
}

@MainActor
struct JukeboxStoreTests {
    private let preferences = InMemoryPreferences()
    private let files = FakeSongFiles()
    private let player = FakePlayer()

    private func store(seed: UInt64 = 1, on date: Date = day(2026, 12, 24)) -> JukeboxStore {
        JukeboxStore(
            preferences: preferences, files: files, player: player,
            occasions: OccasionStore(preferences: preferences, calendar: utc), seed: seed, now: { date })
    }

    private let oneNote = midi([0x00, 0x90, 60, 100, 0x83, 0x60, 0x80, 60, 0] + endOfTrack)

    @Test func goesOnToTheNextEnabledSong() {
        let store = store()
        store.setEnabled(.carol(.silentNight), false)
        store.start()
        #expect(store.current == .carol(.jingleBells))
        player.finish()
        #expect(store.current == .carol(.deckTheHalls))
    }

    @Test func startsOverAfterTheLastSong() throws {
        let store = store()
        store.play(try #require(store.songs.last))
        store.next()
        #expect(store.current == .carol(.jingleBells))
    }

    @Test func staysSilentWithAnEmptyPlaylist() {
        let store = store()
        for song in store.songs { store.setEnabled(song, false) }
        store.start()
        #expect(!store.isPlaying)
        store.play(.carol(.joyToTheWorld))
        player.finish()
        #expect(!store.isPlaying)
        #expect(player.position == nil)
    }

    @Test func aNewInstrumentGoesOnAtTheSamePlace() {
        let store = store()
        store.instrument = .handbells
        #expect(player.played.isEmpty)
        store.start()
        player.begin()
        player.position = 8
        store.instrument = .soundChip
        #expect(player.startsAt == 8)
        #expect(player.played.count == 2)
        #expect(player.instrument == .soundChip)
        #expect(self.store().instrument == .soundChip)
    }

    @Test func theVolumeReachesThePlayerAndIsRemembered() {
        store().volume = 0.8
        #expect(player.volume == 0.8)
        player.volume = 0
        #expect(store().volume == 0.8)
        #expect(player.volume == 0.8)
    }

    @Test func oneButtonStartsAndPauses() {
        let store = store()
        store.toggle()
        player.begin()
        player.position = 7
        #expect(store.isPlaying)
        store.toggle()
        #expect(!store.isPlaying)
        #expect(store.current == .carol(.jingleBells))
        #expect(store.soundingNotes == nil)
        store.toggle()
        #expect(store.isPlaying)
        #expect(store.current == .carol(.jingleBells))
        #expect(player.startsAt == 7)
        player.finish()
        #expect(store.current != .carol(.jingleBells))
        #expect(player.startsAt == 0)
    }

    @Test func startingTwiceDoesNotRestartTheSong() {
        let store = store()
        store.start()
        store.start()
        #expect(player.played.count == 1)
    }

    /// Pausing again must not lose the place, and there is nothing to pause without a song.
    @Test func onlyAPlayingSongPauses() {
        let store = store()
        store.pause()
        #expect(store.nowPlaying == nil)
        store.seek(to: 3)
        #expect(player.played.isEmpty)
        store.start()
        player.begin()
        player.position = 7
        store.pause()
        player.position = 9
        store.pause()
        player.position = nil
        #expect(store.nowPlaying?.elapsed == 7)
    }

    @Test func aSongPausedBeforeItSoundsKeepsItsPlace() {
        let store = store()
        store.start()
        store.seek(to: 5)
        store.pause()
        store.start()
        #expect(player.startsAt == 5)
    }

    @Test func aSongWithoutAnOutputDeviceKeepsItsPlace() throws {
        let store = store()
        store.start()
        player.begin()
        player.loseDevice(at: 9)
        let waiting = try #require(store.nowPlaying)
        #expect(waiting.isPlaying)
        #expect(!waiting.isSounding)
        #expect(waiting.elapsed == 9)
        store.pause()
        store.start()
        #expect(player.startsAt == 9)
    }

    /// macOS only hears about a new place when observers do.
    @Test func observersNoticeASeekBeforeTheSongSounds() async {
        let store = store()
        store.start()
        await confirmation { noticed in
            withObservationTracking {
                _ = store.nowPlaying
            } onChange: {
                noticed()
            }
            store.seek(to: 5)
        }
    }

    @Test func aPausedSongWithABrokenFileLeavesSilence() {
        files.stored["Broken.mid"] = Data("nonsense".utf8)
        let store = store()
        store.start()
        store.pause(at: .init(song: .file("Broken.mid"), seconds: 5, played: []))
        #expect(store.nowPlaying == nil)
        #expect(player.position == nil)
    }

    @Test func anotherSongEndsThePause() {
        let store = store()
        store.start()
        store.pause()
        store.next()
        #expect(store.isPlaying)
        #expect(store.current == .carol(.silentNight))
        store.pause()
        store.play(.carol(.joyToTheWorld))
        #expect(store.isPlaying)
    }

    @Test func aPausedSongGoesOnWithTheNewInstrument() {
        let store = store()
        store.start()
        store.pause()
        store.instrument = .soundChip
        #expect(!store.isPlaying)
        #expect(player.played.count == 1)
        store.start()
        #expect(player.instrument == .soundChip)
    }

    @Test func seekingStaysInsideTheSong() throws {
        let store = store()
        store.start()
        let duration = try #require(store.nowPlaying).duration
        store.seek(to: duration + 5)
        #expect(player.startsAt == duration)
        store.seek(to: -5)
        #expect(player.startsAt == 0)
        #expect(store.isPlaying)
    }

    @Test func seekingInAPausedSongStaysSilent() {
        let store = store()
        store.start()
        store.pause()
        store.seek(to: 4)
        #expect(!store.isPlaying)
        #expect(player.played.count == 1)
        #expect(store.nowPlaying?.elapsed == 4)
        store.start()
        #expect(player.startsAt == 4)
    }

    @Test func nowPlayingFollowsTheSong() throws {
        let store = store()
        store.start()
        let duration = Carol.named(.jingleBells).score.duration
        func expect(_ elapsed: Double, isPlaying: Bool, isSounding: Bool, _ location: SourceLocation = #_sourceLocation)
        {
            let expected = NowPlaying(
                song: .carol(.jingleBells), elapsed: elapsed, duration: duration, isPlaying: isPlaying,
                isSounding: isSounding)
            #expect(store.nowPlaying == expected, sourceLocation: location)
        }
        expect(0, isPlaying: true, isSounding: false)
        player.begin()
        player.position = 2
        expect(2, isPlaying: true, isSounding: true)
        // The last tone rings on after the last note.
        player.position = duration + 1
        expect(duration, isPlaying: true, isSounding: true)
        player.position = -0.01
        expect(0, isPlaying: true, isSounding: true)
        store.pause()
        expect(0, isPlaying: false, isSounding: false)
        store.seek(to: 3)
        store.start()
        expect(3, isPlaying: true, isSounding: false)
        player.begin()
        store.seek(to: 1)
        expect(1, isPlaying: true, isSounding: false)
    }

    @Test func aStoppedSongLeavesNothingBehind() {
        let store = store()
        store.start()
        player.begin()
        store.stop()
        #expect(store.nowPlaying == nil)
        #expect(player.position == nil)
        store.play(.carol(.joyToTheWorld))
        store.pause()
        store.stop()
        store.start()
        #expect(store.isPlaying)
        #expect(player.startsAt == 0)
    }

    @Test func addsAndRemovesAMidiFile() {
        files.incoming["Tune.mid"] = oneNote
        let store = store()
        store.addFile(URL(filePath: "/tmp/Tune.mid"))
        #expect(store.songs.last == .file("Tune.mid"))
        store.play(.file("Tune.mid"))
        store.removeFile(.file("Tune.mid"))
        #expect(!store.isPlaying)
        #expect(files.stored.isEmpty)
        #expect(!store.songs.contains(.file("Tune.mid")))
    }

    @Test func aBrokenFileIsRefusedAndNotKept() {
        files.incoming["Photo.mid"] = Data("JPEG".utf8)
        let store = store()
        store.addFile(URL(filePath: "/tmp/Photo.mid"))
        #expect(store.problem == "Photo.mid can't be added. It isn't a MIDI file.")
        #expect(files.stored.isEmpty)
        #expect(store.songs.count == Carol.ID.allCases.count)
    }

    @Test func aBrokenFileDoesNotEndTheMusic() throws {
        files.stored["Broken.mid"] = Data("nonsense".utf8)
        let store = store()
        store.play(try #require(store.songs.dropLast().last))
        player.finish()
        #expect(store.current == .carol(.jingleBells))
        #expect(store.problem?.contains("Broken can't be played") == true)
        store.play(.file("Broken.mid"))
        #expect(!store.isPlaying)
    }

    @Test func aPlaylistOfBrokenFilesStops() {
        files.stored["Broken.mid"] = Data("nonsense".utf8)
        let store = store()
        for song in store.songs.dropLast() { store.setEnabled(song, false) }
        store.start()
        #expect(!store.isPlaying)
    }

    /// The next `count` songs, as they follow each other without the user.
    private func playlist(_ store: JukeboxStore, _ count: Int) -> [Song?] {
        (0..<count).map { _ in
            if store.isPlaying { player.finish() } else { store.start() }
            return store.current
        }
    }

    @Test func shufflingPlaysEverySongBeforeOneComesAgain() {
        let store = store()
        store.shuffles = true
        let songs = store.songs(of: .christmas)
        let count = songs.count
        let rounds = playlist(store, count * 2)
        #expect(Set(rounds.prefix(count)) == Set(songs))
        #expect(Set(rounds.suffix(count)) == Set(songs))
        #expect(Array(rounds.prefix(count)) != songs)
        #expect(rounds.prefix(count) != rounds.suffix(count))
        #expect(playlist(self.store(seed: 2), count) != Array(rounds.prefix(count)))
    }

    @Test func shufflingIsOffAtFirstAndRemembered() {
        #expect(!store().shuffles)
        store().shuffles = true
        #expect(store().shuffles)
    }

    /// A new round must not start with the song that ended the old one. With three songs that would happen often.
    @Test func shufflingNeverPlaysASongTwiceInARow() {
        let store = store()
        store.shuffles = true
        for song in store.songs.dropFirst(3) { store.setEnabled(song, false) }
        let songs = playlist(store, 60)
        #expect(Set(songs) == Set(store.songs.prefix(3)))
        #expect(zip(songs, songs.dropFirst()).allSatisfy { $0 != $1 })
    }

    @Test func shufflingRepeatsTheOnlySong() {
        let store = store()
        store.shuffles = true
        for song in store.songs.dropFirst() { store.setEnabled(song, false) }
        #expect(playlist(store, 3) == [.carol(.jingleBells), .carol(.jingleBells), .carol(.jingleBells)])
    }

    @Test func aSongTheUserPickedIsHeardToo() {
        let store = store()
        store.shuffles = true
        store.play(.carol(.silentNight))
        #expect(!playlist(store, store.songs(of: .christmas).count - 1).contains(.carol(.silentNight)))
    }

    @Test func shufflingGoesOnAfterABrokenFile() {
        files.stored["Broken.mid"] = Data("nonsense".utf8)
        let store = store()
        store.shuffles = true
        for song in store.songs.dropFirst(2).dropLast() { store.setEnabled(song, false) }
        let songs = playlist(store, 20)
        #expect(Set(songs) == Set(store.songs.prefix(2)))
        store.setEnabled(.carol(.jingleBells), false)
        store.setEnabled(.carol(.silentNight), false)
        player.finish()
        #expect(!store.isPlaying)
    }

    @Test func previousStartsALongerPlayedSongAgain() {
        let store = store()
        store.play(.carol(.silentNight))
        player.begin()
        player.position = JukeboxStore.restartsAfter
        store.previous()
        #expect(store.current == .carol(.silentNight))
        #expect(player.startsAt == 0)
        #expect(player.played.count == 2)
    }

    @Test func previousGoesBackInTheListWhenASongHasJustBegun() {
        let store = store()
        store.setEnabled(.carol(.silentNight), false)
        store.play(.carol(.deckTheHalls))
        player.begin()
        player.position = JukeboxStore.restartsAfter - 0.1
        store.previous()
        #expect(store.current == .carol(.jingleBells))
        // Around the start of the list to its end.
        store.previous()
        #expect(store.current == store.songs(of: .christmas).last)
        #expect(store.current != .carol(.jingleBells))
    }

    @Test func previousPlaysAPausedSong() {
        let store = store()
        store.play(.carol(.silentNight))
        store.seek(to: 20)
        store.pause()
        store.previous()
        #expect(store.isPlaying)
        #expect(store.current == .carol(.silentNight))
        #expect(player.startsAt == 0)
    }

    @Test func previousRepeatsTheOnlySong() {
        let store = store()
        store.previous()
        #expect(store.current == nil)
        for song in store.songs.dropFirst() { store.setEnabled(song, false) }
        for shuffles in [false, true] {
            store.shuffles = shuffles
            store.play(.carol(.jingleBells))
            store.previous()
            #expect(store.current == .carol(.jingleBells))
            #expect(store.isPlaying)
        }
    }

    @Test func previousRetracesAShuffledPlaylist() {
        let store = store()
        store.shuffles = true
        let songs = playlist(store, 5)
        for song in songs.dropLast().reversed() {
            store.previous()
            #expect(store.current == song)
        }
        // Nothing played before the first song.
        store.previous()
        #expect(store.current == songs[0])
        #expect(store.isPlaying)
    }

    @Test func previousPassesOverARemovedFile() {
        files.stored["Tune.mid"] = oneNote
        let store = store()
        store.shuffles = true
        store.play(.carol(.jingleBells))
        store.play(.carol(.deckTheHalls))
        store.play(.file("Tune.mid"))
        store.play(.carol(.deckTheHalls))
        store.removeFile(.file("Tune.mid"))
        store.previous()
        #expect(store.current == .carol(.jingleBells))
        #expect(store.problem == nil)
    }

    @Test func previousFindsAPickedSongThatThePlaylistSkips() {
        let store = store()
        store.shuffles = true
        store.setEnabled(.carol(.silentNight), false)
        store.play(.carol(.silentNight))
        store.next()
        store.previous()
        #expect(store.current == .carol(.silentNight))
    }

    /// Going back in the order of the list counts as playing too.
    @Test func shufflingKnowsWhatPlayedBeforeItWasTurnedOn() {
        let store = store()
        store.play(.carol(.jingleBells))
        store.next()
        store.previous()
        store.shuffles = true
        store.previous()
        #expect(store.current == .carol(.silentNight))
    }

    @Test func previousKnowsASongThatWasStopped() {
        files.stored["Broken.mid"] = Data("nonsense".utf8)
        let store = store()
        store.shuffles = true
        store.play(.carol(.jingleBells))
        store.play(.file("Broken.mid"))
        #expect(!store.isPlaying)
        store.play(.carol(.silentNight))
        store.previous()
        #expect(store.current == .carol(.jingleBells))
    }

    @Test func aSongThatRepeatsCountsOnce() {
        let store = store()
        store.shuffles = true
        store.play(.carol(.silentNight))
        store.play(.carol(.jingleBells))
        store.play(.carol(.jingleBells))
        store.previous()
        #expect(store.current == .carol(.silentNight))
    }

    @Test func soundingNotesFollowThePlayer() {
        let store = store()
        #expect(store.soundingNotes == nil)
        store.play(.carol(.jingleBells))
        player.begin()
        player.position = 0.1
        // D4 in the book, an octave higher in the box.
        #expect(store.soundingNotes?.map(\.pitch) == [74])
    }
}

struct CarolWordingTests {
    @Test(arguments: [Instrument.allCases.map(\.name), Carol.ID.allCases.map { Song.carol($0).title }])
    func everyChoiceReadsDifferently(texts: [String]) {
        expectDistinctWording(texts)
    }

    @Test func aSongSaysWhereItComesFrom() {
        #expect(Song.carol(.silentNight).origin.contains("1818"))
        #expect(Song.file("My tune.mid").title == "My tune")
        #expect(Song.file("My tune.mid").origin == "Your MIDI file")
    }
}

/// Which songs play by themselves on an occasion.
@MainActor
struct RestingSongTests {
    private let preferences = InMemoryPreferences()
    private let files = FakeSongFiles()
    private let player = FakePlayer()
    private let clock = Clock()

    @MainActor
    private final class Clock {
        var now = day(2026, 12, 28)
    }

    private func store() -> JukeboxStore {
        JukeboxStore(
            preferences: preferences, files: files, player: player,
            occasions: OccasionStore(preferences: preferences, calendar: utc), seed: 1, now: { [clock] in clock.now })
    }

    /// The songs that play until one comes again.
    private func round(_ store: JukeboxStore, step: () -> Void) -> [Song] {
        var songs: [Song] = []
        while let current = store.current, !songs.contains(current) {
            songs.append(current)
            step()
        }
        return songs
    }

    private func addTune() {
        files.stored["Tune.mid"] = midi([0x00, 0x90, 60, 100, 0x83, 0x60, 0x80, 60, 0] + endOfTrack)
    }

    @Test func theListPlaysTheSongsOfTheOccasionAndTheUsersOwn() {
        addTune()
        let store = store()
        let newYear = store.songs(of: .newYear)
        #expect(newYear.first == .carol(.auldLangSyne))
        store.start()
        #expect(round(store) { player.finish() } == newYear + [.file("Tune.mid")])
        #expect(round(store) { store.next() } == newYear + [.file("Tune.mid")])
        clock.now = day(2027, 1, 2)
        store.play(.carol(.jingleBells))
        #expect(round(store) { player.finish() } == store.songs(of: .christmas) + [.file("Tune.mid")])
    }

    @Test func aSongOfBothOccasionsNeverRests() {
        let store = store()
        let deckTheHalls = Song.carol(.deckTheHalls)
        for date in [day(2026, 12, 24), day(2026, 12, 28)] { #expect(!store.rests(deckTheHalls, on: date)) }
        #expect(store.songs(of: .newYear).last == deckTheHalls)
        #expect(store.songs(of: .christmas).firstIndex(of: deckTheHalls) == 2)
        #expect(store.rests(.carol(.silentNight), on: day(2026, 12, 28)))
        #expect(!store.rests(.file("Tune.mid"), on: day(2026, 12, 28)))
    }

    /// Previous goes back to what the user heard.
    @Test func previousFindsARestingSongTheUserPickedWhileShuffling() {
        let store = store()
        store.shuffles = true
        store.play(.carol(.silentNight))
        store.next()
        store.previous()
        #expect(store.current == .carol(.silentNight))
    }

    @Test func previousPassesOverRestingSongs() {
        let store = store()
        store.start()
        #expect(
            round(store) { store.previous() } == [.carol(.auldLangSyne)]
                + store.songs(of: .newYear).dropFirst().reversed())
    }

    @Test func shufflingLeavesRestingSongsOut() {
        addTune()
        let store = store()
        store.shuffles = true
        store.start()
        let awake = Set(store.songs(of: .newYear) + [.file("Tune.mid")])
        #expect(Set(round(store) { player.finish() }) == awake)
        #expect(Set(round(store) { store.next() }) == awake)
    }

    @Test func theSwitchBringsTheChristmasSongsBack() {
        let store = store()
        #expect(!store.keepsChristmas)
        store.keepsChristmas = true
        #expect(Occasion.allCases.allSatisfy { store.playsByItself($0, on: clock.now) })
        store.start()
        // The songs of the occasion still come first, and a song of both plays once.
        let christmasOnly = store.songs(of: .christmas).filter { $0 != .carol(.deckTheHalls) }
        #expect(round(store) { player.finish() } == store.songs(of: .newYear) + christmasOnly)
        #expect(store.current == .carol(.auldLangSyne))
        store.shuffles = true
        store.next()
        #expect(Set(round(store) { store.next() }) == Set(store.songs))
        #expect(self.store().keepsChristmas)
        // It says nothing about New Year songs at Christmas.
        #expect(!store.playsByItself(.newYear, on: day(2026, 12, 26)))
    }

    @Test func theOccasionOfTheDayComesFirst() {
        let store = store()
        #expect(store.occasions(on: day(2026, 12, 26)) == [.christmas, .newYear])
        #expect(store.occasions(on: day(2026, 12, 27)) == [.newYear, .christmas])
        #expect(!store.playsByItself(.christmas, on: day(2026, 12, 27)))
        #expect(store.playsByItself(.newYear, on: day(2027, 1, 1)))
    }

    @Test func aClickPlaysARestingSongAndThePlaylistGoesOnAfterIt() {
        let store = store()
        store.play(.carol(.silentNight))
        #expect(store.isPlaying)
        store.pause()
        store.start()
        #expect(store.current == .carol(.silentNight))
        player.finish()
        #expect(store.current == .carol(.auldLangSyne))
    }

    @Test func aSongPlaysToItsEndWhenTheOccasionChanges() {
        clock.now = day(2026, 12, 26)
        let store = store()
        store.play(.carol(.deckTheHalls))
        clock.now = day(2026, 12, 27, hour: 0)
        #expect(store.current == .carol(.deckTheHalls))
        #expect(store.isPlaying)
        player.finish()
        #expect(store.current == .carol(.auldLangSyne))
    }

    @Test func theLastSongAwakeRepeats() {
        let store = store()
        for song in store.songs(of: .newYear).dropFirst() { store.setEnabled(song, false) }
        for shuffles in [false, true] {
            store.shuffles = shuffles
            store.play(.carol(.auldLangSyne))
            player.finish()
            #expect(store.current == .carol(.auldLangSyne))
        }
    }

    @Test func nothingPlaysWhenEverySongRestsOrIsLeftOut() {
        let store = store()
        for song in store.songs(of: .newYear) { store.setEnabled(song, false) }
        for shuffles in [false, true] {
            store.shuffles = shuffles
            store.start()
            #expect(store.current == nil)
            store.play(.carol(.silentNight))
            player.finish()
            #expect(store.current == nil)
        }
    }

    @Test func theOccasionLeavesTheUsersChoiceAlone() {
        let store = store()
        store.setEnabled(.carol(.jingleBells), false)
        store.setEnabled(.carol(.auldLangSyne), false)
        store.start()
        #expect(!round(store) { player.finish() }.contains(.carol(.auldLangSyne)))
        clock.now = day(2027, 1, 2)
        store.next()
        #expect(round(store) { player.finish() } == Array(store.songs(of: .christmas).dropFirst()))
        let reopened = self.store()
        #expect(reopened.songs.filter { !reopened.isEnabled($0) } == [.carol(.jingleBells), .carol(.auldLangSyne)])
    }
}
