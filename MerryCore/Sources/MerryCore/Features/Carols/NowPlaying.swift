/// What macOS shows about the music box, in the menu bar and in Control Center.
public struct NowPlaying: Equatable, Sendable {
    public let song: Song
    /// Seconds into the song, never past its end.
    public let elapsed: Double
    public let duration: Double
    /// False while the song is paused.
    public let isPlaying: Bool
    /// False while the song is paused, and for the moment that it takes to render before the first tone.
    public let isSounding: Bool

    public init(song: Song, elapsed: Double, duration: Double, isPlaying: Bool, isSounding: Bool) {
        self.song = song
        self.elapsed = elapsed
        self.duration = duration
        self.isPlaying = isPlaying
        self.isSounding = isSounding
    }
}
