import Foundation

/// A song on an instrument, ready to sound from any place. It calculates the sound piece by piece when it is needed,
/// because a whole song takes tens to hundreds of megabytes.
public struct Rendition: Sendable {
    /// A note of the song. Times are samples from the start of the song.
    struct Voice: Sendable {
        let tone: Int
        let start: Int
        let end: Int
        /// 1 for the loudness of the tone.
        let level: Float
    }

    var tones: [Tone]
    let voices: [Voice]
    /// How many samples the song has.
    public let count: Int
    public let sampleRate: Double
    var gain: Float = 1
    /// Whether the notes of a tone that ring for a whole piece are added up before their samples are calculated. That
    /// takes much less work in a song with many notes, but rounds differently.
    var addsUpNotes = false

    init(tones: [Tone], voices: [Voice], count: Int, sampleRate: Double) {
        self.tones = tones
        self.voices = voices
        self.count = count
        self.sampleRate = sampleRate
    }

    /// The rest of the song from a sample on, in pieces of some seconds.
    public func pieces(from first: Int, seconds: Double) -> [Range<Int>] {
        let size = Int(sampleRate * seconds)
        return stride(from: first, to: count, by: size).map { $0..<min($0 + size, count) }
    }

    /// The first tones that together have no more than `room` samples.
    func tones(within room: Int) -> Range<Int> {
        var room = room
        return
            0..<(tones.firstIndex { tone in
                room -= tone.count
                return room < 0
            } ?? tones.count)
    }

    func peak(in piece: Range<Int>) throws -> Float {
        try withUnsafeTemporaryAllocation(of: Float.self, capacity: piece.count * 2) { samples in
            let left = UnsafeMutableBufferPointer(rebasing: samples[..<piece.count])
            let right = UnsafeMutableBufferPointer(rebasing: samples[piece.count...])
            try render(piece, left: left, right: right)
            return samples.reduce(0) { max($0, abs($1)) }
        }
    }

    /// Writes a piece of the song into buffers of its size. Throws `CancellationError` when its task is cancelled.
    public func render(
        _ piece: Range<Int>, left: UnsafeMutableBufferPointer<Float>, right: UnsafeMutableBufferPointer<Float>
    ) throws {
        left.initialize(repeating: 0)
        right.initialize(repeating: 0)
        var ringing: [Int: Tone.Waves] = [:]
        for voice in voices where voice.start < piece.upperBound && voice.end > piece.lowerBound {
            try Task.checkCancellation()
            let shift = voice.start - piece.lowerBound
            let steps = max(0, -shift)..<(min(voice.end, piece.upperBound) - voice.start)
            let tone = tones[voice.tone]
            if addsUpNotes, steps.count == piece.count, Double(steps.lowerBound) >= tone.attack {
                ringing[voice.tone, default: .init()].add(tone.waves(at: steps.lowerBound), level: Double(voice.level))
                continue
            }
            let leftLevel = tone.left * voice.level
            let rightLevel = tone.right * voice.level
            tone.forEach(in: steps) { step, sample in
                left[shift &+ step] += sample * leftLevel
                right[shift &+ step] += sample * rightLevel
            }
        }
        for (index, waves) in ringing {
            let tone = tones[index]
            // The attack is over, so any place after it will do.
            let start = Int(tone.attack) + 1
            tone.forEach(in: start..<start + piece.count, from: waves) { step, sample in
                left[step &- start] += sample * tone.left
                right[step &- start] += sample * tone.right
            }
        }
        // The last tones would stop with a click at the end of the song without this.
        let fade = min(count, Int(sampleRate))
        for index in max(piece.lowerBound, count - fade)..<max(piece.upperBound, count - fade) {
            let level = Float(count - 1 - index) / Float(fade)
            left[index - piece.lowerBound] *= level
            right[index - piece.lowerBound] *= level
        }
        for index in left.indices {
            left[index] *= gain
            right[index] *= gain
        }
    }
}
