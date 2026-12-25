import Foundation
import Testing

@testable import MerryCore

struct ToneShelfTests {
    private func key(_ pitch: Int) -> Tone.Key { .init(pitch: pitch, decay: 0, loudness: nil) }
    private func tone(_ count: Int) -> Tone {
        let samples = ToneSamples(limit: count)
        for index in 0..<count { samples.append(Float(index)) }
        return Tone(samples: samples, loudness: 1, ends: [:])
    }

    @Test func aToneKeepsItsSamples() {
        #expect(tone(3).samples.withValues(Array.init) == [0, 1, 2])
        #expect(ToneSamples(limit: 0).withValues(\.isEmpty))
    }

    @Test func knowsWhenEachToneComesAgain() {
        #expect(ToneShelf.nextUses(of: [60, 62, 60, 60, 64].map(key)) == [2, 5, 3, 5, 5])
        #expect(ToneShelf.nextUses(of: []).isEmpty)
    }

    @Test func strikesAToneOnce() {
        var shelf = ToneShelf(room: 100)
        var strikes = 0
        for _ in 0..<3 {
            let tone = shelf.tone(for: key(60), nextUse: 1) {
                strikes += 1
                return tone(10)
            }
            #expect(tone.samples.count == 10)
        }
        #expect(strikes == 1)
        #expect(shelf.used == 10)
    }

    @Test func aFullShelfGivesUpTheTonesNeededLast() {
        var shelf = ToneShelf(room: 30)
        for (pitch, nextUse) in [(60, 9), (62, 5), (64, 7)] {
            _ = shelf.tone(for: key(pitch), nextUse: nextUse) { tone(10) }
        }
        #expect(shelf.tones.count == 3)
        // The first tone is needed again soon now, so the third one goes.
        _ = shelf.tone(for: key(60), nextUse: 4) { tone(10) }
        _ = shelf.tone(for: key(65), nextUse: 6) { tone(10) }
        #expect(Set(shelf.tones.keys) == Set([60, 62, 65].map(key)))
        #expect(shelf.used == 30)
        _ = shelf.tone(for: key(67), nextUse: 3) { tone(25) }
        #expect(Set(shelf.tones.keys) == [key(67)])
        #expect(shelf.used == 25)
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

struct SharedToneTests {
    /// Scaling a shared tone and adding up notes in another order round differently. Nobody hears so little.
    private static let rounding: Float = 2e-6
    /// Low, because the plain music box is slow without optimization.
    private static let sampleRate = 1_000.0

    private func difference(_ notes: [Score.Note], _ instrument: Instrument) -> Float {
        let score = Score(notes: notes)
        let plain = PlainMusicBox(instrument: instrument, sampleRate: Self.sampleRate).play(score)
        guard let sound = try? MusicBox(instrument: instrument, sampleRate: Self.sampleRate).play(score),
            sound.left.count == plain.left.count, sound.right.count == plain.right.count
        else { return .infinity }
        return zip(sound.left + sound.right, plain.left + plain.right).reduce(0) {
            // A sample that isn't a number must not pass.
            $1.0.isFinite ? max($0, abs($1.0 - $1.1)) : .infinity
        }
    }

    /// The start of each carol on one instrument, because whole ones take minutes without optimization.
    @Test func carolsSoundExactlyAsWithoutSharing() {
        for (index, id) in Carol.ID.allCases.enumerated() {
            let instrument = Instrument.allCases[index % Instrument.allCases.count]
            let start = Array(Carol.named(id).score.notes.prefix(24))
            #expect(Set(start.map(\.loudness)).count == 3)
            #expect(difference(start, instrument) == 0, "\(id) on \(instrument)")
        }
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

    @Test(arguments: Instrument.allCases)
    func anySongSoundsAsWithoutSharing(instrument: Instrument) {
        let velocities = [0.1, 0.8, 0.3, 0.5, 0.2]
        forAll(
            seed: 5, count: 15,
            edges: [
                [],
                [Self.note(60, loudness: 0)],
                velocities.map { Self.note(60, loudness: $0) },
                // Each one is softer or louder than the one before, and the last ones are cut off by the end.
                velocities.enumerated().map { Self.note(40, at: Double($0.offset), loudness: $0.element) },
                // Too high for all partials or some, and so low that it rings longer than the song.
                velocities.flatMap { loudness in [127, 60, 0].map { Self.note($0, loudness: loudness) } },
            ], Self.tune
        ) { difference($0, instrument) <= Self.rounding }
    }

    /// This is what makes a song start soon.
    @Test func notesOfAnyLoudnessShareATone() throws {
        let notes = (0..<100).map { Self.note(60 + $0 % 5, at: Double($0) / 10, loudness: Double($0 + 1) / 100) }
        for (instrument, tones) in [(Instrument.musicBox, 5), (.handbells, 5), (.soundChip, 5)] {
            var shelf = ToneShelf(room: .max)
            _ = try MusicBox(instrument: instrument, sampleRate: Self.sampleRate)
                .mix(Score(notes: notes), count: 12_000, shelf: &shelf)
            #expect(shelf.tones.count == tones)
        }
    }

    /// MIDI times are multiples of a tick, so equal lengths differ by a rounding error.
    @Test func onlyTheSoundCardNeedsATonePerLength() throws {
        let notes = [0.3, 0.1 + 0.2, 0.9].map { Self.note(60, length: $0) }
        for (instrument, tones) in [(Instrument.musicBox, 1), (.handbells, 1), (.soundChip, 2)] {
            var shelf = ToneShelf(room: .max)
            _ = try MusicBox(instrument: instrument, sampleRate: Self.sampleRate)
                .mix(Score(notes: notes), count: 4_000, shelf: &shelf)
            #expect(shelf.tones.count == tones)
        }
    }
}
