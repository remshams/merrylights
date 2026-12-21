/// What macOS shows about the music box, in the menu bar and in Control Center.
public struct NowPlaying: Equatable, Sendable {
    public let song: Song
    /// Seconds into the song, never past its end.
    public let elapsed: Double
    public let duration: Double
    /// False while the song is paused.
    public let isPlaying: Bool
    /// False while the song is paused, until its first tone is rendered, and while the Mac has no output device.
    public let isSounding: Bool

    public init(song: Song, elapsed: Double, duration: Double, isPlaying: Bool, isSounding: Bool) {
        self.song = song
        self.elapsed = elapsed
        self.duration = duration
        self.isPlaying = isPlaying
        self.isSounding = isSounding
    }
}

/// What macOS asks of the music box: a button of Now Playing, a media key or a button on headphones.
public enum MediaCommand: Equatable, Sendable {
    case play, pause, toggle, next, previous
    /// Seconds into the song.
    case seek(Double)
}
