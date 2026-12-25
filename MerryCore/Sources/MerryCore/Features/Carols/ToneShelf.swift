import Foundation

/// The samples of a tone in memory pages of their own. macOS gets them back at once when the tone goes. The memory of an
/// array would stay with the app for a while and add to the player's copy of the song.
final class ToneSamples {
    private let pages: UnsafeMutableBufferPointer<Float>
    private(set) var count = 0

    /// Pages that no sample reaches cost nothing, so `limit` may be much too high.
    init(limit: Int) {
        let size = max(limit, 1) * MemoryLayout<Float>.stride
        guard let start = mmap(nil, size, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0), start != MAP_FAILED
        else { fatalError("No memory left for a tone of \(size) bytes") }
        pages = .init(start: start.bindMemory(to: Float.self, capacity: max(limit, 1)), count: max(limit, 1))
    }

    deinit { munmap(pages.baseAddress, pages.count * MemoryLayout<Float>.stride) }

    /// The pages go with this object, so it has to live until `body` is done with them.
    func withValues<Result>(_ body: (UnsafeBufferPointer<Float>) -> Result) -> Result {
        withExtendedLifetime(self) { body(.init(rebasing: pages[..<count])) }
    }

    func append(_ sample: Float) {
        pages[count] = sample
        count += 1
    }
}

/// One struck tone. Notes that differ only in their start and loudness share it.
struct Tone {
    /// What notes need to have in common to share a tone.
    struct Key: Hashable {
        let pitch: Int
        /// Nanoseconds, for an instrument whose tones ring as long as the note. Whole ones, because lengths that a
        /// MIDI file means to be equal differ by a rounding error.
        let decay: Int
        /// Nil when notes of any loudness share the tone.
        let loudness: Double?
    }

    let samples: ToneSamples
    let loudness: Double
    /// How many samples a note of each loudness rings. Softer notes fall silent earlier.
    let ends: [Double: Int]
}

/// Keeps the tones that a song needs again, so `MusicBox` strikes each one only once if there is room.
struct ToneShelf {
    /// How many samples all tones together may have.
    let room: Int
    private(set) var tones: [Tone.Key: (tone: Tone, nextUse: Int)] = [:]
    private(set) var used = 0

    init(room: Int) { self.room = room }

    /// For each key the index at which it comes again, or the number of keys when it doesn't.
    static func nextUses(of keys: [Tone.Key]) -> [Int] {
        var next: [Tone.Key: Int] = [:]
        var uses = [Int](repeating: keys.count, count: keys.count)
        for index in keys.indices.reversed() {
            uses[index] = next.updateValue(index, forKey: keys[index]) ?? keys.count
        }
        return uses
    }

    /// The tone from the shelf, or a new one. When the shelf is full, the tones go that the song needs last or never.
    mutating func tone(for key: Tone.Key, nextUse: Int, strike: () throws -> Tone) rethrows -> Tone {
        if let kept = tones[key]?.tone {
            tones[key]?.nextUse = nextUse
            return kept
        }
        let tone = try strike()
        tones[key] = (tone, nextUse)
        used += tone.samples.count
        while used > room, let last = tones.max(by: { $0.value.nextUse < $1.value.nextUse }) {
            used -= last.value.tone.samples.count
            tones[last.key] = nil
        }
        return tone
    }
}
