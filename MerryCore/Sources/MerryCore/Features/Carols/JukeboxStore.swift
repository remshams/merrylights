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
        var keepsChristmas = false
    }

    struct Bookmark: Equatable {
        let song: Song
        let seconds: Double
        let played: [Song]
    }

    private static let key = "jukebox"
    /// From this many seconds on, `previous` starts the song again instead of going to the one before it.
    static let restartsAfter = 3.0

    private let preferences: any PreferenceStorage
    private let files: any SongFiles
    private let player: any SongPlayer
    private let occasions: OccasionStore
    /// Asked for the date when a song ends, because nobody who could pass the date is there then.
    private let now: @MainActor () -> Date
    private var settings: Settings {
        didSet { if settings != oldValue { preferences.save(settings, for: Self.key) } }
    }

    /// The carols in the order of the book, then the user's own songs.
    private(set) var songs: [Song]
    /// The song that plays or is paused.
    public private(set) var current: Song?
    /// Where the song goes on, in seconds. Nil unless it is paused.
    private var pausedAt: Double?
    /// False until the player has rendered the song, and while the Mac has no output device.
    private var isSounding = false
    /// Goes up when the song starts at another place. Observers of `nowPlaying` would miss that, because they can't
    /// observe the player.
    private(set) var starts = 0
    /// What went wrong with the last file, in words for the user.
    public var problem: String?
    @ObservationIgnored private var score: Score?
    @ObservationIgnored private var random: SeededRandom
    /// The songs that shuffling leaves out until it has tried every other one.
    @ObservationIgnored private var heard: Set<Song> = []
    /// The songs in the order they played, up to the current one, for `previous` while shuffling.
    @ObservationIgnored private var played: [Song] = []

    public init(
        preferences: any PreferenceStorage, files: any SongFiles, player: any SongPlayer, occasions: OccasionStore,
        seed: UInt64, now: @escaping @MainActor () -> Date
    ) {
        self.preferences = preferences
        self.occasions = occasions
        self.now = now
        self.files = files
        self.player = player
        random = SeededRandom(seed: seed)
        settings = preferences.load(Self.key, fallback: Settings())
        songs = Carol.ID.allCases.map(Song.carol) + files.names().map(Song.file)
        player.volume = settings.volume
    }

    public var isPlaying: Bool { current != nil && pausedAt == nil }

    /// What macOS shows about the song, or nil without one.
    public var nowPlaying: NowPlaying? {
        guard let current, let score else { return nil }
        _ = starts
        return NowPlaying(
            song: current, elapsed: min(max(pausedAt ?? player.place, 0), score.duration), duration: score.duration,
            isPlaying: isPlaying, isSounding: isSounding)
    }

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
            // A paused song stays silent and goes on with the new instrument later.
            if isPlaying { sound(from: player.place) }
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

    /// Lets the Christmas songs play by themselves at New Year too.
    public var keepsChristmas: Bool {
        get { settings.keepsChristmas }
        set { settings.keepsChristmas = newValue }
    }

    /// The occasions in the order of the playlist. The one the app celebrates comes first.
    public func occasions(on date: Date) -> [Occasion] {
        let celebrated = occasions.occasion(on: date)
        return [celebrated] + Occasion.allCases.filter { $0 != celebrated }
    }

    /// The songs of an occasion. Those that also belong to it, but more to another one, come last.
    public func songs(of occasion: Occasion) -> [Song] {
        songs.filter { $0.occasions.first == occasion } + songs.filter { $0.occasions.dropFirst().contains(occasion) }
    }

    /// The MIDI files the user added.
    public var ownSongs: [Song] { songs.filter(\.occasions.isEmpty) }

    /// Whether the songs of an occasion play by themselves on a day.
    public func playsByItself(_ occasion: Occasion, on date: Date) -> Bool {
        occasion == occasions.occasion(on: date) || occasion == .christmas && keepsChristmas
    }

    /// Whether only a click plays the song on a day, because it belongs to another occasion.
    public func rests(_ song: Song, on date: Date) -> Bool {
        !song.occasions.isEmpty && !song.occasions.contains { playsByItself($0, on: date) }
    }

    /// Every song once, in the order of the list.
    private var playlist: [Song] {
        var listed: Set<Song> = []
        return (occasions(on: now()).flatMap(songs(of:)) + ownSongs).filter { listed.insert($0).inserted }
    }

    public func isEnabled(_ song: Song) -> Bool { !settings.skipped.contains(song) }

    public func setEnabled(_ song: Song, _ isEnabled: Bool) {
        if isEnabled { settings.skipped.remove(song) } else { settings.skipped.insert(song) }
    }

    /// Plays one song, even one that rests or that the playlist skips. The playlist goes on after it.
    public func play(_ song: Song) {
        problem = nil
        if !begin(song) { stop() }
    }

    /// Goes on with the paused song, or starts the playlist.
    public func start() {
        if current == nil { next() } else if let pausedAt { sound(from: pausedAt) }
    }

    /// Starts without the user, so a paused song that rests doesn't go on.
    func startByItself() {
        if let current, rests(current, on: now()) { next() } else { start() }
    }

    /// Silences the song and remembers the place for `start`.
    public func pause() {
        guard isPlaying else { return }
        pausedAt = player.place
        player.pause()
        isSounding = false
    }

    /// The paused song and where it goes on, or nil when none is paused.
    var bookmark: Bookmark? {
        guard let current, let pausedAt else { return nil }
        return Bookmark(song: current, seconds: pausedAt, played: played)
    }

    /// Goes back to a song that was paused, and leaves it paused.
    func pause(at bookmark: Bookmark) {
        stop()
        guard load(bookmark.song) else { return }
        pausedAt = bookmark.seconds
        played = bookmark.played
        isSounding = false
    }

    /// Moves to another place in the song. A paused song stays paused.
    public func seek(to seconds: Double) {
        guard let score else { return }
        let target = min(max(seconds, 0), score.duration)
        if pausedAt != nil { pausedAt = target } else { sound(from: target) }
    }

    private func sound(from seconds: Double) {
        guard let score else { return }
        starts += 1
        pausedAt = nil
        isSounding = false
        player.play(
            score, with: instrument, from: seconds, onSoundChange: { [weak self] in self?.isSounding = $0 },
            onEnd: { [weak self] in self?.next() })
    }

    /// Starts a song. Returns false when that fails.
    private func begin(_ song: Song) -> Bool {
        guard load(song) else { return false }
        if played.last != song { played.append(song) }
        sound(from: 0)
        return true
    }

    /// Makes a song the current one, still silent. Returns false and says why when its file is missing or broken.
    private func load(_ song: Song) -> Bool {
        heard.insert(song)
        do {
            let score =
                switch song {
                case .carol(let id): Carol.named(id).score
                case .file(let name): try MidiFile.score(from: files.data(named: name))
                }
            self.score = score
            current = song
            return true
        } catch {
            problem = "\(song.title) can't be played. \(Self.explain(error))"
            return false
        }
    }

    /// Plays the first song that works and is enabled and awake, so one broken file doesn't end the music. Returns
    /// false when none does.
    private func playFirst(of candidates: [Song]) -> Bool {
        candidates.contains { isEnabled($0) && !rests($0, on: now()) && begin($0) }
    }

    /// Plays a random song that wasn't heard yet. After the last one a new round begins, but not with the same song.
    private func playShuffled() -> Bool {
        if playFirst(of: songs.filter { !heard.contains($0) }.shuffled(using: &random)) { return true }
        heard = []
        let others = songs.filter { $0 != current }.shuffled(using: &random)
        return playFirst(of: others + songs.filter { $0 == current })
    }

    private func playNextInList() -> Bool {
        let songs = playlist
        let start = current.flatMap(songs.firstIndex(of:)).map { $0 + 1 } ?? 0
        return playFirst(of: Array(songs[start...] + songs[..<start]))
    }

    private func playPreviousInList() -> Bool {
        let songs = playlist
        let index = current.flatMap(songs.firstIndex(of:)) ?? 0
        return playFirst(of: (songs[index...] + songs[..<index]).reversed())
    }

    /// Silences the song and forgets it.
    func stop() {
        player.stop()
        current = nil
        score = nil
    }

    public func toggle() { if isPlaying { pause() } else { start() } }

    /// Goes to the next enabled song that doesn't rest, in the order of the list and around to the first, or in random
    /// order.
    public func next() {
        if !(shuffles ? playShuffled() : playNextInList()) { stop() }
    }

    /// Starts the song again, or goes to the one before it when the song has only just begun. That is the enabled song
    /// before it in the list, or the one that played before it while shuffling.
    public func previous() {
        guard let nowPlaying else { return }
        let goesBack = nowPlaying.elapsed < Self.restartsAfter
        if goesBack, shuffles ? playPreviousInHistory() : playPreviousInList() { return }
        sound(from: 0)
    }

    /// Plays the song that played before the current one, also one that rests or that the playlist skips.
    private func playPreviousInHistory() -> Bool {
        let earlier = played.dropLast()
        // Taking a removed file away can leave the current song next to itself.
        let index = earlier.lastIndex { $0 != current && songs.contains($0) && begin($0) }
        guard let index else { return false }
        played = Array(earlier[...index])
        return true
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
