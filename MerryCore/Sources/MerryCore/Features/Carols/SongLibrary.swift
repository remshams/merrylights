import Foundation

/// A song in the music box: a carol from the book, or a MIDI file the user added.
public enum Song: Hashable, Sendable, Codable, Identifiable {
    case carol(Carol.ID)
    case file(String)

    public var id: Self { self }

    public var title: String {
        switch self {
        case .carol(let id): Carol.named(id).title
        case .file(let name): (name as NSString).deletingPathExtension
        }
    }

    public var origin: String {
        switch self {
        case .carol(let id): Carol.named(id).origin
        case .file: "Your MIDI file"
        }
    }

    /// The occasions the song belongs to, the main one first. Empty for the user's own songs, which play on every day.
    var occasions: [Occasion] {
        switch self {
        case .carol(let id): id.occasions
        case .file: []
        }
    }
}

/// Keeps the MIDI files the user added.
@MainActor
public protocol SongFiles: AnyObject {
    /// Names of the files, in a stable order.
    func names() -> [String]
    func data(named name: String) throws -> Data
    /// Copies a file in and returns its name there.
    func add(_ source: URL) throws -> String
    func remove(_ name: String)
}

/// Plays scores through the speakers.
@MainActor
public protocol SongPlayer: AnyObject {
    var volume: Double { get set }
    /// Seconds into the song that sounds, or nil while nothing does.
    var position: Double? { get }
    /// Where the song is, in seconds, also before it sounds and while the Mac has no output device.
    var place: Double { get }
    /// Plays from a place in the song, given in seconds. `onSoundChange` gets true with the first tone, which can take
    /// a moment because the song has to be prepared. It gets false when the Mac loses its output device. No closure
    /// runs after the song was paused, stopped or replaced.
    func play(
        _ score: Score, with instrument: Instrument, from seconds: Double,
        onSoundChange: @escaping @MainActor (Bool) -> Void,
        onEnd: @escaping @MainActor () -> Void)
    /// Falls silent but keeps the prepared song, so it can go on at once.
    func pause()
    /// Falls silent and forgets the song.
    func stop()
}
