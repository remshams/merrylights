import Foundation

/// The sound a carol is played with.
public enum Instrument: String, CaseIterable, Codable, Sendable {
    case musicBox, handbells, soundChip

    public var name: String {
        switch self {
        case .musicBox: "Music box"
        case .handbells: "Handbells"
        case .soundChip: "1995 sound card"
        }
    }
}

/// Turns a score into stereo sound. It adds up decaying sine waves, so the app ships no audio files.
public struct MusicBox: Sendable {
    public struct Sound: Equatable, Sendable {
        public let left: [Float]
        public let right: [Float]
        public let sampleRate: Double
    }

    /// One sine wave of a struck tone.
    private struct Partial {
        let ratio: Double
        let level: Double
        /// Seconds until the wave is down to a third.
        let decay: Double
    }

    private static let tail = 2.5
    private static let silence = 0.002
    /// A carol has one loudness for its tune, its bass and its chords.
    private static let loudnessesOfACarol = 3

    private let instrument: Instrument
    private let sampleRate: Double

    public init(instrument: Instrument, sampleRate: Double = 44_100) {
        self.instrument = instrument
        self.sampleRate = sampleRate
    }

    /// Throws `CancellationError` when its task is cancelled, for example because the user skipped the song.
    public func play(_ score: Score) throws -> Sound {
        let count = Int((score.duration + Self.tail) * sampleRate)
        // `SpeakerPlayer` copies the sound later. The tones take a little less than that, so they add nothing to the peak.
        var shelf = ToneShelf(room: count * 7 / 4)
        var (left, right) = try mix(score, count: count, shelf: &shelf)
        // The last tones would stop with a click at the end of the recording without this.
        let fade = min(count, Int(sampleRate))
        for index in 0..<fade {
            let level = Float(index) / Float(fade)
            left[count - 1 - index] *= level
            right[count - 1 - index] *= level
        }
        // Scale down only when the loudest chord would clip.
        var peak: Float = 0
        try inSteps(count) { steps in
            for index in steps { peak = max(peak, abs(left[index]), abs(right[index])) }
        }
        if peak > 0.9 {
            let gain = 0.9 / peak
            try inSteps(count) { steps in
                for index in steps {
                    left[index] *= gain
                    right[index] *= gain
                }
            }
        }
        return Sound(left: left, right: right, sampleRate: sampleRate)
    }

    /// Adds up all notes, without the fade and the scaling.
    func mix(_ score: Score, count: Int, shelf: inout ToneShelf) throws -> (left: [Float], right: [Float]) {
        var left = [Float](repeating: 0, count: count)
        var right = left
        let notes = keyedNotes(of: score)
        var loudnesses: [Tone.Key: Set<Double>] = [:]
        for (key, note) in notes { loudnesses[key, default: []].insert(note.loudness) }
        for ((key, note), nextUse) in zip(notes, ToneShelf.nextUses(of: notes.map(\.key))) {
            let start = Int(note.start * sampleRate)
            let tone = try shelf.tone(for: key, nextUse: nextUse) {
                try strike(note, loudnesses: loudnesses[key] ?? [], limit: count - start)
            }
            // High notes sit a little to the right, as on a comb seen from the front.
            let side = min(max(Double(note.pitch - 72) / 40, -0.6), 0.6)
            let level = Float(note.loudness / tone.loudness)
            let leftGain = Float(sqrt((1 - side) / 2)) * 1.2 * level
            let rightGain = Float(sqrt((1 + side) / 2)) * 1.2 * level
            // The end of the sound cuts off a tone that still rings.
            try inSteps(min(tone.ends[note.loudness] ?? tone.samples.count, count - start)) { steps in
                Self.add(tone.samples, steps, times: leftGain, to: &left, at: start)
                Self.add(tone.samples, steps, times: rightGain, to: &right, at: start)
            }
        }
        return (left, right)
    }

    /// The notes that sound, in the order in which they are mixed, each with the key of its tone.
    private func keyedNotes(of score: Score) -> [(key: Tone.Key, note: Score.Note)] {
        let notes = score.notes.filter { $0.loudness > 0 }
        let isLikeACarol = Set(notes.map(\.loudness)).count <= Self.loudnessesOfACarol
        let keyed = notes.map { note in
            let decay = instrument == .soundChip ? Int((chipDecay(of: note) * 1e9).rounded()) : 0
            let key = Tone.Key(pitch: note.pitch, decay: decay, loudness: isLikeACarol ? note.loudness : nil)
            return (key: key, note: note)
        }
        if isLikeACarol { return keyed }
        // A MIDI file can have more tones than the shelf has room for, so all notes of a tone come together. Adding
        // them up in another order changes only the rounding.
        return keyed.sorted {
            ($0.key.pitch, $0.key.decay, $0.note.start) < ($1.key.pitch, $1.key.decay, $1.note.start)
        }
    }

    /// Does long work in steps, so that rendering stops soon after the user skipped the song.
    private func inSteps(_ count: Int, work: (Range<Int>) -> Void) throws {
        let size = 65_536
        for start in stride(from: 0, to: count, by: size) {
            try Task.checkCancellation()
            work(start..<min(start + size, count))
        }
    }

    private static func add(
        _ samples: ToneSamples, _ steps: Range<Int>, times gain: Float, to channel: inout [Float], at start: Int
    ) {
        // Checking every index would keep the compiler from adding several samples at once, hence the buffers and `&+`.
        samples.withValues { samples in
            channel.withUnsafeMutableBufferPointer { channel in
                for index in steps { channel[start &+ index] += samples[index] * gain }
            }
        }
    }

    private func chipDecay(of note: Score.Note) -> Double { min(max(0.12, note.length * 0.8), 3) }

    private func partials(for note: Score.Note) -> [Partial] {
        // Low tones ring longer, as longer teeth of the comb do.
        let ring = 1.1 * pow(2, Double(76 - note.pitch) / 30)
        switch instrument {
        case .musicBox:
            return [
                Partial(ratio: 1, level: 1, decay: ring),
                Partial(ratio: 2.003, level: 0.28, decay: ring * 0.5),
                Partial(ratio: 5.42, level: 0.16, decay: 0.07),
                Partial(ratio: 8.9, level: 0.05, decay: 0.03),
            ]
        case .handbells:
            return [
                Partial(ratio: 0.5, level: 0.3, decay: ring * 1.8),
                Partial(ratio: 1, level: 0.9, decay: ring * 1.4),
                Partial(ratio: 2, level: 0.45, decay: ring * 0.8),
                Partial(ratio: 3.01, level: 0.3, decay: ring * 0.45),
                Partial(ratio: 4.2, level: 0.12, decay: ring * 0.2),
            ]
        case .soundChip:
            // The first odd harmonics of a square wave.
            return [1.0, 3, 5, 7].map {
                Partial(ratio: $0, level: 0.55 / $0, decay: chipDecay(of: note))
            }
        }
    }

    /// Makes one tone for notes of these loudnesses, until the loudest has faded or `limit` samples are done.
    private func strike(_ note: Score.Note, loudnesses: Set<Double>, limit: Int) throws -> Tone {
        var ringing = loudnesses.sorted(by: >)
        let loudest = ringing.first ?? note.loudness
        let base = 440 * pow(2, Double(note.pitch - 69) / 12)
        // Low accompaniment would drown the tune without this.
        let gain = loudest * 0.22
        // One lane for each partial. No instrument has more than eight.
        var cosine = SIMD8<Double>.zero
        var sine = SIMD8<Double>.zero
        var turnCosine = SIMD8<Double>.zero
        var turnSine = SIMD8<Double>.zero
        let audible = partials(for: note).filter { base * $0.ratio < sampleRate * 0.45 }
        for (lane, partial) in audible.enumerated() {
            // Each step rotates the wave and shrinks it, which is far cheaper than calling sin per sample.
            let step = 2 * .pi * base * partial.ratio / sampleRate
            let shrink = exp(-1 / (partial.decay * sampleRate))
            cosine[lane] = gain * partial.level
            turnCosine[lane] = cos(step) * shrink
            turnSine[lane] = sin(step) * shrink
        }
        let attack = 0.002 * sampleRate
        let samples = ToneSamples(limit: limit)
        var ends: [Double: Int] = [:]
        try inSteps(limit) { steps in
            for offset in steps {
                var sample = 0.0
                var energy = 0.0
                for lane in audible.indices {
                    sample += sine[lane]
                    energy += abs(cosine[lane]) + abs(sine[lane])
                }
                while let softest = ringing.last, energy * (softest / loudest) < Self.silence {
                    ends[softest] = offset
                    ringing.removeLast()
                }
                if ringing.isEmpty { return }
                samples.append(Float(sample * min(1, Double(offset) / attack)))
                (cosine, sine) = (cosine * turnCosine - sine * turnSine, cosine * turnSine + sine * turnCosine)
            }
        }
        return Tone(samples: samples, loudness: loudest, ends: ends)
    }
}
