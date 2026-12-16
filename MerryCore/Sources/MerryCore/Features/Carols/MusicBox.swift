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

    public let instrument: Instrument
    public let sampleRate: Double

    public init(instrument: Instrument, sampleRate: Double = 44_100) {
        self.instrument = instrument
        self.sampleRate = sampleRate
    }

    /// Throws `CancellationError` when its task is cancelled, for example because the user skipped the song.
    public func play(_ score: Score) throws -> Sound {
        let count = Int((score.duration + Self.tail) * sampleRate)
        var left = [Float](repeating: 0, count: count)
        var right = left
        for (index, note) in score.notes.enumerated() {
            if index.isMultiple(of: 16) { try Task.checkCancellation() }
            // High notes sit a little to the right, as on a comb seen from the front.
            let side = min(max(Double(note.pitch - 72) / 40, -0.6), 0.6)
            let leftGain = Float(sqrt((1 - side) / 2)) * 1.2
            let rightGain = Float(sqrt((1 + side) / 2)) * 1.2
            let start = Int(note.start * sampleRate)
            strike(note) { offset, sample in
                let position = start + offset
                guard position < count else { return false }
                left[position] += sample * leftGain
                right[position] += sample * rightGain
                return true
            }
        }
        // The last tones would stop with a click at the end of the recording without this.
        let fade = min(count, Int(sampleRate))
        for index in 0..<fade {
            let level = Float(index) / Float(fade)
            left[count - 1 - index] *= level
            right[count - 1 - index] *= level
        }
        // Scale down only when the loudest chord would clip.
        let peak = max(left.lazy.map(abs).max() ?? 0, right.lazy.map(abs).max() ?? 0)
        if peak > 0.9 {
            let gain = 0.9 / peak
            for index in left.indices {
                left[index] *= gain
                right[index] *= gain
            }
        }
        return Sound(left: left, right: right, sampleRate: sampleRate)
    }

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
            return [1.0, 3, 5, 7].map { Partial(ratio: $0, level: 0.55 / $0, decay: max(0.12, note.length * 0.8)) }
        }
    }

    /// Adds one tone sample by sample until `emit` returns false or every wave has faded.
    private func strike(_ note: Score.Note, emit: (Int, Float) -> Bool) {
        let base = 440 * pow(2, Double(note.pitch - 69) / 12)
        // Low accompaniment would drown the tune without this.
        let gain = note.loudness * 0.22
        var waves: [(cosine: Double, sine: Double, turnCosine: Double, turnSine: Double)] = []
        for partial in partials(for: note) where base * partial.ratio < sampleRate * 0.45 {
            // Each step rotates the wave and shrinks it, which is far cheaper than calling sin per sample.
            let step = 2 * .pi * base * partial.ratio / sampleRate
            let shrink = exp(-1 / (partial.decay * sampleRate))
            waves.append((gain * partial.level, 0, cos(step) * shrink, sin(step) * shrink))
        }
        let attack = 0.002 * sampleRate
        var offset = 0
        while true {
            var sample = 0.0
            var energy = 0.0
            for index in waves.indices {
                let wave = waves[index]
                sample += wave.sine
                energy += abs(wave.cosine) + abs(wave.sine)
                waves[index].cosine = wave.cosine * wave.turnCosine - wave.sine * wave.turnSine
                waves[index].sine = wave.cosine * wave.turnSine + wave.sine * wave.turnCosine
            }
            if energy < Self.silence { return }
            let fadeIn = min(1, Double(offset) / attack)
            guard emit(offset, Float(sample * fadeIn)) else { return }
            offset += 1
        }
    }
}
