import Foundation

/// Finds the tones that start in a sound. Tones an octave apart count as the same one.
public struct ToneDetector: Sendable {
    /// Four octaves from the C below middle C. Lower tones are too close together to tell apart in a short window.
    private static let pitches = 48..<96
    /// Enough for the highest pitch. Fewer samples cost less.
    private static let neededRate = 8000.0
    private static let windowSeconds = 0.085
    /// Quieter sound is noise.
    private static let quietest: Float = 0.001
    /// A tone counts when it has at least this part of the loudest tone's level.
    private static let audiblePart: Float = 0.4
    /// A tone starts when it gets this much louder than it was on average.
    private static let rise: Float = 1.3
    /// How much a new level changes the average.
    private static let averaging: Float = 0.15

    /// How many samples become one.
    private let thinning: Int
    private let window: [Float]
    /// What Goertzel's algorithm needs to measure each pitch.
    private let coefficients: [Float]
    private var sum: Float = 0
    private var summed = 0
    private var samples: [Float] = []
    private var averages = [Float](repeating: 0, count: 12)

    public init(sampleRate: Double) {
        thinning = max(1, Int(sampleRate / Self.neededRate))
        let rate = sampleRate / Double(thinning)
        let length = Int(rate * Self.windowSeconds)
        window = (0..<length).map { Float(0.5 - 0.5 * cos(2 * .pi * Double($0) / Double(length))) }
        coefficients = Self.pitches.map { pitch in
            let frequency = 440 * pow(2, Double(pitch - 69) / 12)
            return Float(2 * cos(2 * .pi * frequency / rate))
        }
    }

    /// Takes the next samples and returns the tones that start in them, from 0 for C to 11 for B. A tone that starts
    /// may come back several times in a row.
    public mutating func hear(_ sound: some Sequence<Float>) -> Set<Int> {
        var started: Set<Int> = []
        for sample in sound {
            // Another app may play far too loud samples, or ones that are no number, which would spoil the averages for
            // good. In this order, `max` also replaces NaN.
            sum += min(1, max(-1, sample))
            summed += 1
            guard summed == thinning else { continue }
            samples.append(sum / Float(thinning))
            (sum, summed) = (0, 0)
            guard samples.count == window.count else { continue }
            started.formUnion(startingTones())
            samples.removeFirst(window.count / 4)
        }
        return started
    }

    private mutating func startingTones() -> [Int] {
        let levels = toneLevels()
        let loudest = levels.max() ?? 0
        let started = levels.indices.filter {
            levels[$0] > loudest * Self.audiblePart && levels[$0] > averages[$0] * Self.rise
        }
        for (tone, level) in levels.enumerated() { averages[tone] += (level - averages[tone]) * Self.averaging }
        return started
    }

    /// How loud each of the 12 tones is, over all octaves.
    private func toneLevels() -> [Float] {
        var levels = [Float](repeating: 0, count: 12)
        let energy = samples.reduce(0) { $0 + $1 * $1 } / Float(samples.count)
        guard energy > Self.quietest * Self.quietest else { return levels }
        let windowed = zip(samples, window).map { $0 * $1 }
        let loudness = coefficients.map { Self.loudness(of: $0, in: windowed) }
        // A tone also sounds a little like its neighbors, so only a pitch that is louder than both counts.
        for index in loudness.indices.dropFirst().dropLast()
        where loudness[index] > loudness[index - 1] && loudness[index] > loudness[index + 1] {
            levels[(Self.pitches.lowerBound + index) % 12] += loudness[index]
        }
        return levels
    }

    private static func loudness(of coefficient: Float, in samples: [Float]) -> Float {
        var last: Float = 0
        var beforeLast: Float = 0
        for sample in samples { (last, beforeLast) = (sample + coefficient * last - beforeLast, last) }
        return max(0, last * last + beforeLast * beforeLast - coefficient * last * beforeLast).squareRoot()
    }
}
