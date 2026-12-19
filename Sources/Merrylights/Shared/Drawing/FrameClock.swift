/// Tells a scene how far to move for each frame.
///
/// It is the only place that bounds the step. Snow and charms move by what they get.
struct FrameClock {
    /// After a longer break the scene goes on where it was instead of jumping. A frame at the slowest `FrameRate` must
    /// fit in, and so must `ShortcutFade.duration`: a garland from before the break then fades in one frame.
    static let longestStep = 0.2
    private var last: Double?

    /// Seconds since the last frame, or 0 for the first one and when the Mac's clock stepped back.
    mutating func step(to time: Double) -> Double {
        defer { last = time }
        return min(max(time - (last ?? time), 0), Self.longestStep)
    }
}
