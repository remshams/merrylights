/// Counts flashes in the brightness of a light, frame by frame. It doesn't use `FlashLimit`, so that a mistake there
/// can't hide in the tests.
enum FlashCount {
    /// The most flashes that start within `window` frames. A flash starts when the light, which is dark at first, has
    /// risen by more than `change` from its darkest point since the last one.
    static func most(in levels: [Double], change: Double, window: Int) -> Int {
        var (low, high, isRising) = (0.0, 0.0, false)
        let flashes = levels.indices.filter { frame in
            let level = levels[frame]
            low = min(low, level)
            high = max(high, level)
            if isRising, level < high - change { (isRising, low) = (false, level) }
            // A hair more, because adding up levels rounds.
            guard !isRising, level > low + change + 1e-9 else { return false }
            (isRising, high) = (true, level)
            return true
        }
        return flashes.map { start in flashes.count { (start..<start + window).contains($0) } }.max() ?? 0
    }
}
