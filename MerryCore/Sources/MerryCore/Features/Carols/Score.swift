import Foundation

/// A song as plain notes in seconds, whether it came from the carol book or a MIDI file.
public struct Score: Equatable, Sendable {
    public struct Note: Equatable, Sendable {
        /// MIDI number, 60 is middle C.
        public let pitch: Int
        public let start: Double
        public let length: Double
        /// 0 to 1.
        public let loudness: Double
        /// The tune, as opposed to its accompaniment.
        public let isMelody: Bool

        public init(pitch: Int, start: Double, length: Double, loudness: Double, isMelody: Bool) {
            self.pitch = pitch
            self.start = start
            self.length = length
            self.loudness = loudness
            self.isMelody = isMelody
        }
    }

    /// Seconds until a light has forgotten its note.
    private static let fade = 2.2

    /// A light flashes at most twice a second, so a tone the tune repeats faster lights up only every other time.
    private static let shortestRepeat = 0.5

    /// Sorted by start.
    public let notes: [Note]
    /// The notes the lights glow with: the tune, without repeats that come too fast.
    let cues: [Note]
    public let duration: Double

    public init(notes: [Note]) {
        self.notes = notes.sorted { ($0.start, $0.pitch) < ($1.start, $1.pitch) }
        cues = Self.cues(in: self.notes)
        duration = notes.map { $0.start + $0.length }.max() ?? 0
    }

    private static func cues(in notes: [Note]) -> [Note] {
        // Every octave of a tone shares its lights.
        var lastStart: [Int: Double] = [:]
        return notes.filter { note in
            let tone = note.pitch % 12
            guard note.isMelody, note.start - (lastStart[tone] ?? -.infinity) >= shortestRepeat else { return false }
            lastStart[tone] = note.start
            return true
        }
    }

    /// The cues that still glow, newest first.
    func sounding(at time: Double) -> [Note] {
        // Binary search for the first note after `time`, because a MIDI file can hold thousands.
        var low = 0
        var high = cues.count
        while low < high {
            let middle = (low + high) / 2
            if cues[middle].start <= time { low = middle + 1 } else { high = middle }
        }
        return cues[..<low].reversed().prefix { time - $0.start <= Self.fade }
    }
}
