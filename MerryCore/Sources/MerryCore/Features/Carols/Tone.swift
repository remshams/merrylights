import Foundation

/// All samples of a tone in memory pages of their own. macOS gets them back at once when the tone drops them. The memory
/// of an array would stay with the app.
final class ToneSamples: @unchecked Sendable {  // Nothing changes them after `init`.
    private let pages: UnsafeMutableBufferPointer<Float>

    init(of tone: Tone) {
        let count = max(tone.count, 1)
        let size = count * MemoryLayout<Float>.stride
        guard let start = mmap(nil, size, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0), start != MAP_FAILED
        else { fatalError("No memory left for a tone of \(size) bytes") }
        pages = .init(start: start.bindMemory(to: Float.self, capacity: count), count: count)
        tone.forEach(in: 0..<tone.count) { pages[$0] = $1 }
    }

    deinit { munmap(pages.baseAddress, pages.count * MemoryLayout<Float>.stride) }

    /// The pages go with this object, so it has to live until `body` is done with them.
    func withValues(_ body: (UnsafeBufferPointer<Float>) -> Void) {
        withExtendedLifetime(self) { body(.init(pages)) }
    }
}

/// One struck tone. Notes that differ only in their start and loudness share it. It keeps only a few of its samples'
/// waves and calculates the samples between them again whenever they sound, because the samples of all tones would take
/// as much memory as a whole carol.
struct Tone: Sendable {
    /// What notes need to have in common to share a tone.
    struct Key: Hashable, Sendable {
        let pitch: Int
        /// Nanoseconds, for an instrument whose tones ring as long as the note. Whole ones, because lengths that a
        /// MIDI file means to be equal differ by a rounding error.
        let decay: Int
        /// Nil when notes of any loudness share the tone.
        let loudness: Double?
    }

    /// The sine waves of a tone at one sample, one lane for each. No instrument has more than five.
    struct Waves: Sendable {
        var cosine = SIMD8<Double>.zero
        var sine = SIMD8<Double>.zero

        /// The tone is silent soon after this is small.
        var energy: Double {
            var energy = 0.0
            for lane in cosine.indices { energy += abs(cosine[lane]) + abs(sine[lane]) }
            return energy
        }

        var sample: Double { sine[0] + sine[1] + sine[2] + sine[3] + sine[4] }

        /// Adds other waves of the same tone. The sum goes on like a single wave.
        mutating func add(_ other: Waves, level: Double) {
            cosine += other.cosine * level
            sine += other.sine * level
        }

        /// Goes to the next sample. A call for each sample would take longer than the calculation.
        @inline(__always)
        mutating func turn(by step: Waves) {
            (cosine, sine) = (cosine * step.cosine - sine * step.sine, cosine * step.sine + sine * step.cosine)
        }
    }

    /// How many samples lie between two whose waves the tone keeps.
    static let spacing = 4_096

    let loudness: Double
    /// How far the waves turn and shrink from one sample to the next.
    private let step: Waves
    /// How many samples the tone takes to get loud. It would start with a click without this.
    let attack: Double
    /// How loud the tone is on each side.
    let left: Float
    let right: Float
    /// How many samples a note of each loudness rings. Softer notes fall silent earlier.
    private(set) var ends: [Double: Int] = [:]
    private(set) var count = 0
    private var kept: [Waves] = []
    /// All samples, only while many notes need them in a short time.
    var samples: ToneSamples?

    /// Makes one tone for notes of these loudnesses, until the loudest has faded to `silence` or `limit` samples are
    /// done.
    init(
        waves: Waves, step: Waves, attack: Double, left: Float, right: Float, loudnesses: Set<Double>, silence: Double,
        limit: Int
    ) {
        var ringing = loudnesses.sorted(by: >)
        loudness = ringing.first ?? 0
        self.step = step
        self.attack = attack
        self.left = left
        self.right = right
        var waves = waves
        while count < limit {
            let energy = waves.energy
            while let softest = ringing.last, energy * (softest / loudness) < silence {
                ends[softest] = count
                ringing.removeLast()
            }
            if ringing.isEmpty { break }
            if count.isMultiple(of: Self.spacing) { kept.append(waves) }
            count += 1
            waves.turn(by: step)
        }
    }

    /// Hands over some samples of the tone and their places in it.
    func forEach(in range: Range<Int>, _ body: (Int, Float) -> Void) {
        if let samples {
            // Checking every index would keep the compiler from adding several samples at once.
            return samples.withValues { samples in for index in range { body(index, samples[index]) } }
        }
        guard !range.isEmpty else { return }
        forEach(in: range, from: waves(at: range.lowerBound), body)
    }

    /// The same for other waves than the ones a struck tone has at the start of the range.
    func forEach(in range: Range<Int>, from start: Waves, _ body: (Int, Float) -> Void) {
        var waves = start
        let loud = min(max(Int(attack.rounded(.up)), range.lowerBound), range.upperBound)
        for index in range.lowerBound..<loud {
            body(index, Float(waves.sample * (Double(index) / attack)))
            waves.turn(by: step)
        }
        for index in loud..<range.upperBound {
            body(index, Float(waves.sample))
            waves.turn(by: step)
        }
    }

    /// The waves at a sample before the end of the tone.
    func waves(at index: Int) -> Waves {
        var waves = kept[index / Self.spacing]
        for _ in 0..<index % Self.spacing { waves.turn(by: step) }
        return waves
    }
}
