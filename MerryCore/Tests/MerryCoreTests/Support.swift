import Foundation
import Testing

@testable import MerryCore

let utc: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    return calendar
}()

func day(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
    utc.date(from: DateComponents(year: year, month: month, day: day, hour: hour)) ?? .distantPast
}

/// Checks that a rule holds for every edge case and then for `count` inputs that `generate` makes. The seed is fixed,
/// so every run checks the same inputs and the mutation tests give the same result twice. Change the seed by hand to
/// look further, and keep an input that breaks the rule as an edge case. When a mutant survives, add the input that
/// shows it as an edge case instead of trying seeds until one does.
func forAll<Input>(
    seed: UInt64, count: Int = 100, edges: [Input] = [], sourceLocation: SourceLocation = #_sourceLocation,
    _ generate: (inout SeededRandom) -> Input, holds rule: (Input) -> Bool
) {
    for (index, input) in edges.enumerated() where !rule(input) {
        Issue.record("Edge case \(index) breaks the rule: \(input)", sourceLocation: sourceLocation)
        return
    }
    var random = SeededRandom(seed: seed)
    for index in 0..<count {
        let input = generate(&random)
        guard rule(input) else {
            Issue.record("Input \(index) of seed \(seed) breaks the rule: \(input)", sourceLocation: sourceLocation)
            return
        }
    }
}

/// Counts when a light gets visibly brighter, by a tenth of the full brightness. It doesn't use `FlashLimit`, so that a
/// mistake there can't hide in the tests.
struct FlashCounter {
    private var low: Double
    private var high: Double
    private var isRising: Bool
    /// The times when the flashes started.
    private(set) var flashes: [Double] = []

    /// A light that is lit already, or one that is dark.
    init(isLit: Bool = true) { (low, high, isRising) = isLit ? (1, 1, true) : (0, 0, false) }

    mutating func see(_ level: Double, at time: Double) {
        low = min(low, level)
        high = max(high, level)
        if isRising, level < high - 0.1 { (isRising, low) = (false, level) }
        // A hair more, because adding up levels rounds.
        guard !isRising, level > low + 0.1 + 1e-9 else { return }
        (isRising, high) = (true, level)
        flashes.append(time)
    }
}

extension SeededRandom {
    mutating func int(_ range: ClosedRange<Int>) -> Int { Int.random(in: range, using: &self) }
    mutating func double(_ range: ClosedRange<Double>) -> Double { Double.random(in: range, using: &self) }
    mutating func bool(_ chance: Double = 0.5) -> Bool { unit < chance }

    /// One of the values, for numbers that matter more than the ones between them.
    mutating func pick<Value>(_ values: [Value]) -> Value { values[int(0...values.count - 1)] }
}

final class FakePictures: CharmPictures {
    struct NotAPicture: Error {}
    var stored: Set<UUID> = []
    var rejects = false

    func add(from source: URL, id: UUID) throws {
        if rejects { throw NotAPicture() }
        stored.insert(id)
    }
    func remove(_ id: UUID) { stored.remove(id) }
}

final class FakeSongFiles: SongFiles {
    var stored: [String: Data] = [:]
    var incoming: [String: Data] = [:]

    func names() -> [String] { stored.keys.sorted() }
    func data(named name: String) throws -> Data { try #require(stored[name], "\(name) is missing") }
    func add(_ source: URL) throws -> String {
        let name = source.lastPathComponent
        let data = try #require(incoming[name])
        stored[name] = data
        return name
    }
    func remove(_ name: String) { stored[name] = nil }
}

final class FakePlayer: SongPlayer {
    var volume = 0.0
    var position: Double?
    var played: [Score] = []
    /// Where the last song starts, in seconds.
    private(set) var startsAt = 0.0
    var place: Double { position ?? startsAt }
    var instrument: Instrument?
    private var onSoundChange: (@MainActor (Bool) -> Void)?
    private var onEnd: (@MainActor () -> Void)?

    func play(
        _ score: Score, with instrument: Instrument, from seconds: Double,
        onSoundChange: @escaping @MainActor (Bool) -> Void, onEnd: @escaping @MainActor () -> Void
    ) {
        played.append(score)
        self.instrument = instrument
        position = nil
        startsAt = seconds
        self.onSoundChange = onSoundChange
        self.onEnd = onEnd
    }
    func pause() {
        position = nil
        onSoundChange = nil
        onEnd = nil
    }
    func stop() { pause() }
    /// The song is rendered and its first tone sounds.
    func begin() {
        position = startsAt
        onSoundChange?(true)
    }
    /// The Mac has no output device any more.
    func loseDevice(at seconds: Double) {
        position = nil
        startsAt = seconds
        onSoundChange?(false)
    }
    func finish() { onEnd?() }
}

final class FakeSystemAudio: SystemAudio {
    var permissionHolder = "this app"
    /// How often the store started to listen. Each time, macOS may ask the user.
    private(set) var starts = 0
    private(set) var checks = 0
    var otherApps = OtherApps(arePlaying: true, useMicrophone: false, isMacMuted: false)
    /// True while a report waits for `report()`, as it does while macOS asks for the permission.
    var delaysReports = false
    private var waitingReport: (@MainActor (OtherApps) -> Void)?
    var isListening: Bool { onTones != nil }
    private var onTones: (@MainActor (Set<Int>, Double) -> Void)?
    private var onFailure: (@MainActor () -> Void)?
    private var onAnswer: (@MainActor () -> Void)?

    func start(
        onAnswer: @escaping @MainActor () -> Void, onTones: @escaping @MainActor (Set<Int>, Double) -> Void,
        onFailure: @escaping @MainActor () -> Void
    ) {
        starts += 1
        self.onAnswer = onAnswer
        self.onTones = onTones
        self.onFailure = onFailure
    }
    func stop() {
        onTones = nil
        onFailure = nil
    }
    func checkOtherApps(report: @escaping @MainActor (OtherApps) -> Void) {
        checks += 1
        if delaysReports { waitingReport = report } else { report(otherApps) }
    }
    /// Hands over the report that waited.
    func report() {
        let report = waitingReport
        waitingReport = nil
        report?(otherApps)
    }
    func play(_ tones: Set<Int>, at time: Double) { onTones?(tones, time) }
    func fail() { onFailure?() }
    /// The user answers the question for the permission, which stays open after `stop`.
    func answer() { onAnswer?() }
}

/// Builds a one-track MIDI file from raw track bytes.
func midi(_ track: [UInt8], division: UInt16 = 480) -> Data {
    var bytes = Array("MThd".utf8) + [0, 0, 0, 6, 0, 0, 0, 1, UInt8(division >> 8), UInt8(division & 0xFF)]
    bytes += Array("MTrk".utf8) + [0, 0, UInt8(track.count >> 8), UInt8(track.count & 0xFF)] + track
    return Data(bytes)
}

let endOfTrack: [UInt8] = [0x00, 0xFF, 0x2F, 0x00]

/// The compiler makes sure that every case of a choice has a text, but not that the text was changed after copying a
/// line.
func expectDistinctWording(_ texts: [String], sourceLocation: SourceLocation = #_sourceLocation) {
    #expect(texts.count > 1, sourceLocation: sourceLocation)
    #expect(!texts.contains(""), sourceLocation: sourceLocation)
    #expect(Set(texts).count == texts.count, sourceLocation: sourceLocation)
}
