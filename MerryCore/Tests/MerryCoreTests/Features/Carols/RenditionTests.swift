import Foundation
import Testing

@testable import MerryCore

extension Rendition {
    /// The whole song from a sample on, put together from its pieces.
    func sound(from first: Int = 0) throws -> (left: [Float], right: [Float]) {
        var sound: (left: [Float], right: [Float]) = ([], [])
        for piece in pieces(from: first, seconds: 2) {
            var left = [Float](repeating: .nan, count: piece.count)
            var right = left
            try left.withUnsafeMutableBufferPointer { left in
                try right.withUnsafeMutableBufferPointer { try render(piece, left: left, right: $0) }
            }
            sound.left += left
            sound.right += right
        }
        return sound
    }
}

/// `MusicBox` shares tones between notes. This one makes every tone of every note anew, so the two can be compared.
private struct PlainMusicBox {
    let instrument: Instrument
    let sampleRate: Double

    func play(_ score: Score) -> (left: [Float], right: [Float]) {
        let count = Int((score.duration + 2.5) * sampleRate)
        var left = [Float](repeating: 0, count: count)
        var right = left
        for note in score.notes {
            let side = min(max(Double(note.pitch - 72) / 40, -0.6), 0.6)
            let gains = (left: Float(sqrt((1 - side) / 2)) * 1.2, right: Float(sqrt((1 + side) / 2)) * 1.2)
            let start = Int(note.start * sampleRate)
            for (index, sample) in tone(note, limit: count - start).enumerated() {
                left[start + index] += sample * gains.left
                right[start + index] += sample * gains.right
            }
        }
        let fade = min(count, Int(sampleRate))
        for index in 0..<fade {
            left[count - 1 - index] *= Float(index) / Float(fade)
            right[count - 1 - index] *= Float(index) / Float(fade)
        }
        let peak = (left + right).reduce(0) { max($0, abs($1)) }
        guard peak > 0.9 else { return (left, right) }
        return (left.map { $0 * (0.9 / peak) }, right.map { $0 * (0.9 / peak) })
    }

    /// Ratio to the note's frequency, level and seconds of decay of each sine wave.
    private func partials(_ note: Score.Note) -> [(ratio: Double, level: Double, decay: Double)] {
        let ring = 1.1 * pow(2, Double(76 - note.pitch) / 30)
        switch instrument {
        case .musicBox: return [(1, 1, ring), (2.003, 0.28, ring * 0.5), (5.42, 0.16, 0.07), (8.9, 0.05, 0.03)]
        case .handbells:
            return [
                (0.5, 0.3, ring * 1.8), (1, 0.9, ring * 1.4), (2, 0.45, ring * 0.8), (3.01, 0.3, ring * 0.45),
                (4.2, 0.12, ring * 0.2),
            ]
        case .soundChip: return [1.0, 3, 5, 7].map { ($0, 0.55 / $0, min(max(0.12, note.length * 0.8), 3)) }
        }
    }

    private func tone(_ note: Score.Note, limit: Int) -> [Float] {
        let base = 440 * pow(2, Double(note.pitch - 69) / 12)
        var waves = partials(note).filter { base * $0.ratio < sampleRate * 0.45 }.map { partial in
            let step = 2 * .pi * base * partial.ratio / sampleRate
            let shrink = exp(-1 / (partial.decay * sampleRate))
            return (
                cosine: note.loudness * 0.22 * partial.level, sine: 0.0, turnCosine: cos(step) * shrink,
                turnSine: sin(step) * shrink
            )
        }
        var samples: [Float] = []
        while samples.count < limit {
            var sample = 0.0
            var energy = 0.0
            for index in waves.indices {
                let wave = waves[index]
                sample += wave.sine
                energy += abs(wave.cosine) + abs(wave.sine)
                waves[index].cosine = wave.cosine * wave.turnCosine - wave.sine * wave.turnSine
                waves[index].sine = wave.cosine * wave.turnSine + wave.sine * wave.turnCosine
            }
            if energy < 0.002 { break }
            samples.append(Float(sample * min(1, Double(samples.count) / (0.002 * sampleRate))))
        }
        return samples
    }
}

struct RenditionTests {
    /// Scaling a shared tone and adding up notes in another order round differently. Nobody hears so little.
    private static let rounding: Float = 2e-6
    /// Low, because the plain music box is slow without optimization.
    private static let sampleRate = 1_000.0

    private func rehearse(_ notes: [Score.Note], _ instrument: Instrument) async throws -> Rendition {
        try await MusicBox(instrument: instrument, sampleRate: Self.sampleRate).rehearse(Score(notes: notes))
    }

    private func difference(_ samples: [Float], _ others: [Float]) -> Float {
        guard samples.count == others.count else { return .infinity }
        return zip(samples, others).reduce(0) {
            // A sample that isn't a number must not pass.
            $1.0.isFinite ? max($0, abs($1.0 - $1.1)) : .infinity
        }
    }

    private func difference(_ notes: [Score.Note], _ instrument: Instrument) async throws -> Float {
        let plain = PlainMusicBox(instrument: instrument, sampleRate: Self.sampleRate).play(Score(notes: notes))
        let sound = try await rehearse(notes, instrument).sound()
        return max(difference(sound.left, plain.left), difference(sound.right, plain.right))
    }

    /// The start of each carol on one instrument, because whole ones take minutes without optimization.
    @Test func carolsSoundExactlyAsWithoutSharing() async throws {
        for (index, id) in Carol.ID.allCases.enumerated() {
            let instrument = Instrument.allCases[index % Instrument.allCases.count]
            let start = Array(Carol.named(id).score.notes.prefix(24))
            #expect(Set(start.map(\.loudness)).count == 3)
            #expect(try await difference(start, instrument) == 0, "\(id) on \(instrument)")
        }
    }

    @Test func noCarolHasManyNotes() {
        for id in Carol.ID.allCases {
            let score = Carol.named(id).score
            #expect(Double(score.notes.count) < score.duration * MusicBox.manyNotes, "\(id)")
        }
    }

    @Test func onlyManyNotesAreAddedUpFirst() async throws {
        #expect(try await rehearse(Self.bigFile(), .musicBox).addsUpNotes)
        #expect(try await !rehearse([Self.note(60)], .musicBox).addsUpNotes)
    }

    private static func note(
        _ pitch: Int, at start: Double = 0, length: Double = 1, loudness: Double = 0.8
    ) -> Score.Note {
        .init(pitch: pitch, start: start, length: length, loudness: loudness, isMelody: true)
    }

    /// Notes as from a MIDI file. Few pitches and lengths come often, so that notes share tones.
    private static func tune(_ random: inout SeededRandom) -> [Score.Note] {
        let pitches = (0..<random.int(1...6)).map { _ in random.int(0...80) }
        return (0..<random.int(0...20)).map { _ in
            note(
                random.pick(pitches), at: random.double(0...3),
                length: random.bool() ? 0.5 : random.double(0.01...4),
                loudness: Double(random.int(1...127)) / 127 * 0.8)
        }
    }

    /// Enough notes that those of a tone are added up before their samples are calculated.
    private static func bigFile() -> [Score.Note] {
        var random = SeededRandom(seed: 6)
        return (0..<200).map { index in
            note(
                random.int(20...50), at: Double(index) / 25, length: random.pick([0.5, 4]),
                loudness: Double(random.int(1...127)) / 127 * 0.8)
        }
    }

    @Test(arguments: Instrument.allCases)
    func anySongSoundsAsWithoutSharing(instrument: Instrument) async throws {
        let velocities = [0.1, 0.8, 0.3, 0.5, 0.2]
        var songs = [
            [],
            [Self.note(60, loudness: 0)],
            velocities.map { Self.note(60, loudness: $0) },
            // Each one is softer or louder than the one before, and the last ones are cut off by the end.
            velocities.enumerated().map { Self.note(40, at: Double($0.offset), loudness: $0.element) },
            // Too high for all partials or some, and so low that it rings longer than the song.
            velocities.flatMap { loudness in [127, 60, 0].map { Self.note($0, loudness: loudness) } },
            Self.bigFile(),
        ]
        var random = SeededRandom(seed: 5)
        songs += (0..<15).map { _ in Self.tune(&random) }
        for (index, song) in songs.enumerated() {
            #expect(try await difference(song, instrument) <= Self.rounding, "Song \(index)")
        }
    }

    /// Seeking renders other pieces than playing from the start, but the song has to sound the same.
    @Test(arguments: Instrument.allCases)
    func aSongSoundsTheSameFromAnyPlace(instrument: Instrument) async throws {
        // The first note rings longer than the distance between the waves that a tone keeps.
        let calm = [Self.note(0, length: 9)] + (0..<20).map { Self.note(60 + $0 % 5, at: Double($0) / 2) }
        for (song, rounding) in [(calm, 0), (Self.bigFile(), Self.rounding)] {
            let rendition = try await rehearse(song, instrument)
            let whole = try rendition.sound()
            for first in [1, 1_999, 2_000, 4_321, rendition.count - 1] {
                let rest = try rendition.sound(from: first)
                #expect(difference(rest.left, Array(whole.left[first...])) <= rounding, "from \(first)")
                #expect(difference(rest.right, Array(whole.right[first...])) <= rounding, "from \(first)")
            }
            #expect(rendition.pieces(from: rendition.count, seconds: 2).isEmpty)
        }
    }

    /// The samples of the tones take as much memory as a whole carol.
    @Test func aRehearsedSongKeepsNoSamples() async throws {
        let rendition = try await rehearse(Self.bigFile(), .musicBox)
        #expect(!rendition.tones.isEmpty)
        #expect(rendition.tones.allSatisfy { $0.samples == nil })
        #expect(rendition.pieces(from: 0, seconds: 2).map(\.count).max() == Int(2 * Self.sampleRate))
    }

    @Test func onlyAsManyTonesKeepTheirSamplesAsFit() async throws {
        let rendition = try await rehearse([60, 62, 64].map { Self.note($0) }, .musicBox)
        let counts = rendition.tones.map(\.count)
        try #require(counts.count == 3)
        let two = counts[0] + counts[1]
        #expect(rendition.tones(within: 0) == 0..<0)
        #expect(rendition.tones(within: two - 1) == 0..<1)
        #expect(rendition.tones(within: two) == 0..<2)
        #expect(rendition.tones(within: .max) == 0..<3)
    }

    /// The tones of a big file don't all fit, but that must not change the sound.
    @Test func aToneSoundsTheSameWithItsSamples() async throws {
        var rendition = try await rehearse([Self.note(30, length: 2), Self.note(60, at: 1)], .handbells)
        let sound = try rendition.sound()
        for tone in rendition.tones.indices {
            rendition.tones[tone].samples = ToneSamples(of: rendition.tones[tone])
        }
        #expect(try rendition.sound() == sound)
    }

    /// This is what makes a song start soon.
    @Test func notesOfAnyLoudnessShareATone() async throws {
        let notes = (0..<100).map { Self.note(60 + $0 % 5, at: Double($0) / 10, loudness: Double($0 + 1) / 100) }
        for instrument in Instrument.allCases {
            #expect(try await rehearse(notes, instrument).tones.count == 5)
        }
    }

    /// MIDI times are multiples of a tick, so equal lengths differ by a rounding error.
    @Test func onlyTheSoundCardNeedsATonePerLength() async throws {
        let notes = [0.3, 0.1 + 0.2, 0.9].map { Self.note(60, length: $0) }
        for (instrument, tones) in [(Instrument.musicBox, 1), (.handbells, 1), (.soundChip, 2)] {
            #expect(try await rehearse(notes, instrument).tones.count == tones)
        }
    }
}
