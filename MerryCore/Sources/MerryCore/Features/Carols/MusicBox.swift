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
    /// One sine wave of a struck tone.
    private struct Partial {
        let ratio: Double
        let level: Double
        /// Seconds until the wave is down to a third.
        let decay: Double
    }

    private static let tail = 2.5
    private static let silence = 0.002
    /// Notes a second. No carol has as many, so all of them sound exactly as if each note were calculated by itself.
    static let manyNotes = 10.0
    /// How many samples of tones may be in memory while a song is prepared. All tones of a carol fit.
    private static let roomForTones = 12_500_000
    /// A carol has one loudness for its tune, its bass and its chords.
    private static let loudnessesOfACarol = 3

    private let instrument: Instrument
    private let sampleRate: Double

    public init(instrument: Instrument, sampleRate: Double = 44_100) {
        self.instrument = instrument
        self.sampleRate = sampleRate
    }

    /// Prepares the whole song on all cores, without keeping its sound. Throws `CancellationError` when its task is
    /// cancelled, for example because the user skipped the song.
    @concurrent
    public func rehearse(_ score: Score) async throws -> Rendition {
        var rendition = try await rendition(of: score)
        // The loudest place is only known after the whole song, which is much faster with the samples of the tones.
        let kept = rendition.tones(within: Self.roomForTones)
        let samples = try await inParallel(Array(kept)) { [rendition] in ToneSamples(of: rendition.tones[$0]) }
        for (tone, samples) in zip(kept, samples) { rendition.tones[tone].samples = samples }
        let peaks = try await inParallel(rendition.pieces(from: 0, seconds: 0.5)) { [rendition] in
            try rendition.peak(in: $0)
        }
        for tone in rendition.tones.indices { rendition.tones[tone].samples = nil }
        rendition.addsUpNotes = Double(rendition.voices.count) > score.duration * Self.manyNotes
        // Scale down only when the loudest chord would clip.
        if let peak = peaks.max(), peak > 0.9 { rendition.gain = 0.9 / peak }
        return rendition
    }

    /// Works on each item in a task of its own, so that a busy core holds up only one of them.
    private func inParallel<Item: Sendable, Result: Sendable>(
        _ items: [Item], work: @escaping @Sendable (Item) throws -> Result
    ) async throws -> [Result] {
        try await withThrowingTaskGroup { group in
            for (index, item) in items.enumerated() {
                group.addTask {
                    try Task.checkCancellation()
                    return (index, try work(item))
                }
            }
            return try await group.reduce(into: []) { $0.append($1) }.sorted { $0.0 < $1.0 }.map(\.1)
        }
    }

    /// The notes that sound and their tones. Notes share a tone where they can.
    private func rendition(of score: Score) async throws -> Rendition {
        let count = Int((score.duration + Self.tail) * sampleRate)
        let notes = score.notes.filter { $0.loudness > 0 }
        // Scaling a tone rounds differently, so a carol gets a tone for each loudness.
        let isLikeACarol = Set(notes.map(\.loudness)).count <= Self.loudnessesOfACarol
        var indices: [Tone.Key: Int] = [:]
        var groups: [[Score.Note]] = []
        let tonesOfNotes = notes.map { note in
            let key = Tone.Key(
                pitch: note.pitch, decay: instrument == .soundChip ? Int((chipDecay(of: note) * 1e9).rounded()) : 0,
                loudness: isLikeACarol ? note.loudness : nil)
            let index = indices[key] ?? groups.count
            if index == groups.count { groups.append([]) }
            indices[key] = index
            groups[index].append(note)
            return index
        }
        let tones = try await inParallel(groups) { notes in
            // The first note of a tone rings longest before the end of the song.
            strike(notes[0], loudnesses: Set(notes.map(\.loudness)), limit: count - Int(notes[0].start * sampleRate))
        }
        // The voices keep the order of the notes, because adding them up in another one rounds differently.
        let voices = zip(notes, tonesOfNotes).map { note, index in
            let start = Int(note.start * sampleRate)
            return Rendition.Voice(
                tone: index, start: start, end: start + (tones[index].ends[note.loudness] ?? tones[index].count),
                level: Float(note.loudness / tones[index].loudness))
        }
        return Rendition(tones: tones, voices: voices, count: count, sampleRate: sampleRate)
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

    private func strike(_ note: Score.Note, loudnesses: Set<Double>, limit: Int) -> Tone {
        let base = 440 * pow(2, Double(note.pitch - 69) / 12)
        // Low accompaniment would drown the tune without this.
        let gain = (loudnesses.max() ?? 0) * 0.22
        var waves = Tone.Waves()
        var step = Tone.Waves()
        for (lane, partial) in partials(for: note).filter({ base * $0.ratio < sampleRate * 0.45 }).enumerated() {
            // Each step rotates the wave and shrinks it, which is far cheaper than calling sin per sample.
            let angle = 2 * .pi * base * partial.ratio / sampleRate
            let shrink = exp(-1 / (partial.decay * sampleRate))
            waves.cosine[lane] = gain * partial.level
            step.cosine[lane] = cos(angle) * shrink
            step.sine[lane] = sin(angle) * shrink
        }
        // High notes sit a little to the right, as on a comb seen from the front.
        let side = min(max(Double(note.pitch - 72) / 40, -0.6), 0.6)
        return Tone(
            waves: waves, step: step, attack: 0.002 * sampleRate, left: Float(sqrt((1 - side) / 2)) * 1.2,
            right: Float(sqrt((1 + side) / 2)) * 1.2, loudnesses: loudnesses, silence: Self.silence, limit: limit)
    }
}
