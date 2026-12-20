import Foundation
import Observation

/// The music box: which songs it plays, how they sound and what plays now.
@MainActor
@Observable
public final class JukeboxStore {
    struct Settings: Codable, Equatable {
        var skipped: Set<Song> = []
        var volume = 0.5
        var instrument = Instrument.musicBox
        /// Off at first, so a Mac nobody is using doesn't sing in an empty room.
        var playsInNightShow = false
        var shuffles = false
    }

    private static let key = "jukebox"

    private let preferences: any PreferenceStorage
    private let files: any SongFiles
    private let player: any SongPlayer
    private var settings: Settings {
        didSet { if settings != oldValue { preferences.save(settings, for: Self.key) } }
    }

    public private(set) var songs: [Song]
    public private(set) var current: Song?
    /// What went wrong with the last file, in words for the user.
    public var problem: String?
    @ObservationIgnored private var score: Score?
    @ObservationIgnored private var random: SeededRandom
    /// The songs that shuffling leaves out until it has tried every other one.
    @ObservationIgnored private var heard: Set<Song> = []

    public init(preferences: any PreferenceStorage, files: any SongFiles, player: any SongPlayer, seed: UInt64) {
        self.preferences = preferences
        self.files = files
        self.player = player
        random = SeededRandom(seed: seed)
        settings = preferences.load(Self.key, fallback: Settings())
        songs = Carol.ID.allCases.map(Song.carol) + files.names().map(Song.file)
        player.volume = settings.volume
    }

    public var isPlaying: Bool { current != nil }

    public var volume: Double {
        get { settings.volume }
        set {
            settings.volume = newValue
            player.volume = settings.volume
        }
    }

    public var instrument: Instrument {
        get { settings.instrument }
        set {
            guard newValue != settings.instrument else { return }
            settings.instrument = newValue
            if let current { play(current) }
        }
    }

    public var playsInNightShow: Bool {
        get { settings.playsInNightShow }
        set { settings.playsInNightShow = newValue }
    }

    /// Whether the playlist plays in random order.
    public var shuffles: Bool {
        get { settings.shuffles }
        set { settings.shuffles = newValue }
    }

    public func isEnabled(_ song: Song) -> Bool { !settings.skipped.contains(song) }

    public func setEnabled(_ song: Song, _ isEnabled: Bool) {
        if isEnabled { settings.skipped.remove(song) } else { settings.skipped.insert(song) }
    }

    /// Plays one song, even one the playlist skips. The playlist goes on after it.
    public func play(_ song: Song) {
        problem = nil
        if !begin(song) { stop() }
    }

    public func start() { if !isPlaying { next() } }

    /// Starts a song. Returns false and says why when its file is missing or broken.
    private func begin(_ song: Song) -> Bool {
        heard.insert(song)
        do {
            let score =
                switch song {
                case .carol(let id): Carol.named(id).score
                case .file(let name): try MidiFile.score(from: files.data(named: name))
                }
            self.score = score
            current = song
            player.play(score, with: instrument) { [weak self] in self?.next() }
            return true
        } catch {
            problem = "\(song.title) can't be played. \(Self.explain(error))"
            return false
        }
    }

    /// Plays the first enabled song that works, so one broken file doesn't end the music. Returns false when none does.
    private func playFirst(of candidates: [Song]) -> Bool {
        candidates.contains { isEnabled($0) && begin($0) }
    }

    /// Plays a random song that wasn't heard yet. After the last one a new round begins, but not with the same song.
    private func playShuffled() -> Bool {
        if playFirst(of: songs.filter { !heard.contains($0) }.shuffled(using: &random)) { return true }
        heard = []
        let others = songs.filter { $0 != current }.shuffled(using: &random)
        return playFirst(of: others + songs.filter { $0 == current })
    }

    private func playInOrder() -> Bool {
        let start = current.flatMap(songs.firstIndex(of:)).map { $0 + 1 } ?? 0
        return playFirst(of: Array(songs[start...] + songs[..<start]))
    }

    public func stop() {
        player.stop()
        current = nil
        score = nil
    }

    public func toggle() { if isPlaying { stop() } else { start() } }

    /// Goes to the next enabled song, in the order of the list and around to the first, or in random order.
    public func next() {
        if !(shuffles ? playShuffled() : playInOrder()) { stop() }
    }

    public func addFile(_ url: URL) {
        do {
            let name = try files.add(url)
            do {
                _ = try MidiFile.score(from: files.data(named: name))
            } catch {
                files.remove(name)
                throw error
            }
            songs.append(.file(name))
            problem = nil
        } catch {
            problem = "\(url.lastPathComponent) can't be added. \(Self.explain(error))"
        }
    }

    public func removeFile(_ song: Song) {
        guard case .file(let name) = song else { return }
        if current == song { stop() }
        files.remove(name)
        songs.removeAll { $0 == song }
        settings.skipped.remove(song)
    }

    /// The notes the lights glow with now and how many seconds ago each one started, or nil while the box is silent.
    public var soundingNotes: [(pitch: Int, age: Double)]? {
        guard let position = player.position, let score else { return nil }
        return score.sounding(at: position).map { ($0.pitch, position - $0.start) }
    }

    private static func explain(_ error: any Error) -> String {
        switch error as? MidiFile.Failure {
        case .notMidi: "It isn't a MIDI file."
        case .damaged: "The file is damaged."
        case .noNotes: "It has no notes."
        case .tooLong: "It is longer than 10 minutes."
        case nil: error.localizedDescription
        }
    }
}
