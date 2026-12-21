/// When the lights of each tone last lit up. Every octave of a tone shares its lights.
struct ToneLights: Equatable {
    /// A light flashes at most twice a second, so a tone that repeats faster lights up only every other time.
    static let shortestRepeat = 0.5
    /// Seconds until a light has forgotten its note.
    static let fade = 2.2

    private(set) var starts: [Int: Double] = [:]

    /// Lights a tone up. Returns false when its lights lit up too recently.
    mutating func light(_ pitch: Int, at time: Double) -> Bool {
        let tone = pitch % 12
        guard time - (starts[tone] ?? -.infinity) >= Self.shortestRepeat else { return false }
        starts[tone] = time
        return true
    }
}
