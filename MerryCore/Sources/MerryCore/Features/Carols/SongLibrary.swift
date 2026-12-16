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
    /// Seconds since the playing song started, or nil while nothing sounds.
    var position: Double? { get }
    func play(_ score: Score, with instrument: Instrument, onEnd: @escaping @MainActor () -> Void)
    func stop()
}
