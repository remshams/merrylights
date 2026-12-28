import AVFAudio
import MerryCore
import Synchronization
import Testing

@testable import Merrylights

/// Plays into an engine that no speaker belongs to, so the tests are silent and need no output device.
struct SpeakerPlayerTests {
    private let calls = Calls()
    private let engine: NotingEngine
    private let node: NotingNode
    private let clock = StoppedClock()
    private let player: SpeakerPlayer
    private static let song = Score(notes: [.init(pitch: 72, start: 0, length: 1, loudness: 1, isMelody: true)])

    init() throws {
        engine = NotingEngine(calls: calls)
        node = NotingNode(calls: calls)
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2))
        try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 4096)
        player = SpeakerPlayer(engine: engine, node: node, now: { [clock] in clock.now })
    }

    /// Core Audio takes longer than a frame for each of these calls, so the decorations stuttered at every new song.
    @Test func anotherSongNeverHoldsUpTheMainThread() async throws {
        try await playSong()
        try await playSong()
        player.stop()
        // The stop before the first song, a start and a stop for each song, and the stop of the player.
        let expected: [Calls.Name] = [
            .stopNode, .stopEngine, .startEngine, .playNode, .stopNode, .stopEngine, .startEngine, .playNode, .stopNode,
            .stopEngine,
        ]
        #expect(try await eventually { calls.names == expected })
        #expect(!calls.cameFromMainThread)
    }

    /// The start may be under way when the user pauses. The song must not sound, or look as if it did, afterwards.
    @Test func aPauseBeatsTheStartOfItsSong() async throws {
        try await playSong()
        player.pause()
        var reports = 0
        player.play(Self.song, with: .musicBox, from: 0, onSoundChange: { _ in reports += 1 }, onEnd: { reports += 1 })
        player.pause()
        #expect(player.position == nil)
        #expect(try await eventually { calls.names.count { $0 == .stopEngine } == 4 })
        #expect(!node.isPlaying)
        #expect(!engine.isRunning)
        // Lets the report of the start arrive, if there is one.
        await Task.yield()
        clock.advance(by: .seconds(1))
        #expect(reports == 0)
        #expect(player.place == 0)
    }

    /// The lights ask for the position in every frame. The node answers only after a start that is under way.
    @Test func theLightsNeverWaitForAStart() async throws {
        var asked = 0
        engine.whileStarting = { [player] in
            _ = player.position
            asked += 1
        }
        try await playSong()
        #expect(asked == 1)
        #expect(!calls.names.contains(.askNode))
    }

    @Test func aSongGoesOnWhereItWasAfterAChangeOfTheOutputDevice() async throws {
        var reports: [Bool] = []
        var place = 0.0
        player.play(
            Self.song, with: .musicBox, from: 0,
            onSoundChange: { [player] in
                reports.append($0)
                if !$0 { place = player.place }
            }, onEnd: {})
        #expect(try await eventually { reports == [true] })
        clock.advance(by: .seconds(1))
        NotificationCenter.default.post(name: .AVAudioEngineConfigurationChange, object: engine)
        #expect(try await eventually { reports == [true, false, true] })
        #expect(place == 1)
    }

    private func playSong() async throws {
        var isSounding = false
        player.play(Self.song, with: .musicBox, from: 0, onSoundChange: { isSounding = $0 }, onEnd: {})
        #expect(try await eventually { isSounding })
    }
}

/// Moves only when a test moves it. Other tests can hold up the main thread until a song is over by a real clock.
private nonisolated final class StoppedClock: Sendable {
    private let time = Mutex(SuspendingClock.now)

    var now: SuspendingClock.Instant { time.withLock { $0 } }

    func advance(by duration: Duration) { time.withLock { $0 += duration } }
}

/// The calls that reached Core Audio and can take long.
private nonisolated final class Calls: Sendable {
    enum Name { case startEngine, stopEngine, playNode, stopNode, askNode }

    private let noted = Mutex<(names: [Name], cameFromMainThread: Bool)>(([], false))

    var names: [Name] { noted.withLock { $0.names } }
    var cameFromMainThread: Bool { noted.withLock { $0.cameFromMainThread } }

    func note(_ name: Name) {
        noted.withLock {
            $0.names.append(name)
            if Thread.isMainThread { $0.cameFromMainThread = true }
        }
    }
}

private nonisolated final class NotingEngine: AVAudioEngine, @unchecked Sendable {
    private let calls: Calls
    /// Runs on the main thread in the middle of a start.
    @MainActor var whileStarting: (() -> Void)?

    init(calls: Calls) {
        self.calls = calls
        super.init()
    }

    override func start() throws {
        calls.note(.startEngine)
        // A start on the main thread would wait for itself here.
        if !Thread.isMainThread { DispatchQueue.main.sync { whileStarting?() } }
        try super.start()
    }

    override func stop() {
        super.stop()
        calls.note(.stopEngine)
    }
}

private nonisolated final class NotingNode: AVAudioPlayerNode, @unchecked Sendable {
    private let calls: Calls

    init(calls: Calls) {
        self.calls = calls
        super.init()
    }

    override var isPlaying: Bool {
        calls.note(.askNode)
        return super.isPlaying
    }

    override func playAudio() throws {
        calls.note(.playNode)
        try super.playAudio()
    }

    override func stop() {
        calls.note(.stopNode)
        super.stop()
    }
}
