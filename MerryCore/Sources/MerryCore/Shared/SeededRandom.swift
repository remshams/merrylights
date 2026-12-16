/// SplitMix64. The same seed gives the same snowfall and the same order of surprises, so tests and snapshots repeat.
public struct SeededRandom: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) { state = seed }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }

    /// The next number in 0..<1.
    var unit: Double {
        mutating get { Double(next() >> 11) / Double(1 << 53) }
    }
}

/// A fixed pseudo-random number in 0..<1 for an index, for drawing code that needs the same scatter every frame.
public func scatter(_ index: Int, _ salt: Int = 0) -> Double {
    var random = SeededRandom(seed: UInt64(bitPattern: Int64(index &* 7919 &+ salt &* 104_729)))
    return random.unit
}
