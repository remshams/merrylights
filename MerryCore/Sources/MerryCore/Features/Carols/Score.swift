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

    /// Sorted by start.
    public let notes: [Note]
    public let duration: Double

    public init(notes: [Note]) {
        self.notes = notes.sorted { ($0.start, $0.pitch) < ($1.start, $1.pitch) }
        duration = notes.map { $0.start + $0.length }.max() ?? 0
    }

    /// The melody notes that still glow in the lights.
    func sounding(at time: Double) -> [Note] {
        // Binary search for the first note after `time`, because a MIDI file can hold thousands.
        var low = 0
        var high = notes.count
        while low < high {
            let middle = (low + high) / 2
            if notes[middle].start <= time { low = middle + 1 } else { high = middle }
        }
        return notes[..<low].reversed().prefix { time - $0.start <= Self.fade }.filter(\.isMelody)
    }
}
