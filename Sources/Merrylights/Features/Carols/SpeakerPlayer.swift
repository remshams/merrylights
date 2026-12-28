import AVFAudio
import MerryCore

/// Renders a score in the background and plays it with some room around it.
final class SpeakerPlayer: SongPlayer {
    private let speaker: Speaker
    private let now: @Sendable () -> SuspendingClock.Instant
    private var rendering: Task<Void, Never>?
    /// The rendered song and what it was rendered from. A paused song keeps it, so it can go on at once.
    private var sound: (buffer: AVReadOnlyAudioPCMBuffer, score: Score, instrument: Instrument)?
    private var onSoundChange: (@MainActor (Bool) -> Void)?
    /// Nil while the player is paused or stopped.
    private var onEnd: (@MainActor () -> Void)?
    /// Where in the song the speaker started or will start, in seconds.
    private var offset = 0.0
    /// When the speaker started. The engine forgets its position as soon as the output device changes.
    private var startedAt: SuspendingClock.Instant?
    /// Goes up with each stop, so what an older start reports is ignored.
    private var playback = 0

    var volume = 0.5 {
        didSet {
            let level = Float(volume * volume)
            perform { $0.setVolume(level) }
        }
    }

    /// Tests pass an engine, a node and a time of their own.
    init(
        engine: AVAudioEngine = AVAudioEngine(), node: AVAudioPlayerNode = AVAudioPlayerNode(),
        now: @escaping @Sendable () -> SuspendingClock.Instant = { .now }
    ) {
        speaker = Speaker(engine: engine, node: node)
        self.now = now
        NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.resumeAfterDeviceChange() }
        }
    }

    var position: Double? {
        // While the speaker starts or stops, its node would keep the main thread waiting.
        guard startedAt != nil, let played = speaker.secondsPlayed else { return nil }
        return offset + played
    }

    var place: Double { position ?? placeByClock }

    /// Where the song is by the clock, for when the engine has forgotten its position.
    private var placeByClock: Double { offset + (startedAt.map { $0.duration(to: now()) / .seconds(1) } ?? 0) }

    func play(
        _ score: Score, with instrument: Instrument, from seconds: Double,
        onSoundChange: @escaping @MainActor (Bool) -> Void, onEnd: @escaping @MainActor () -> Void
    ) {
        pause()
        offset = seconds
        self.onSoundChange = onSoundChange
        self.onEnd = onEnd
        if let sound, sound.score == score, sound.instrument == instrument { return start() }
        sound = nil
        rendering = Task { [weak self] in
            guard let buffer = try? await Self.render(score, with: instrument), !Task.isCancelled, let self
            else { return }
            sound = (buffer, score, instrument)
            start()
        }
    }

    func stop() {
        pause()
        sound = nil
    }

    func pause() {
        rendering?.cancel()
        rendering = nil
        onSoundChange = nil
        onEnd = nil
        silence()
    }

    private func silence() {
        startedAt = nil
        playback += 1
        perform { $0.stop() }
    }

    @concurrent
    private nonisolated static func render(
        _ score: Score, with instrument: Instrument
    ) async throws -> AVReadOnlyAudioPCMBuffer? {
        try buffer(of: MusicBox(instrument: instrument).play(score))
    }

    private nonisolated static func buffer(of sound: MusicBox.Sound) -> AVReadOnlyAudioPCMBuffer? {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sound.sampleRate, channels: 2),
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(sound.left.count)),
            let channels = buffer.floatChannelData
        else { return nil }
        buffer.frameLength = buffer.frameCapacity
        for (channel, samples) in [sound.left, sound.right].enumerated() {
            samples.withUnsafeBufferPointer { source in
                guard let base = source.baseAddress else { return }
                channels[channel].update(from: base, count: source.count)
            }
        }
        return AVReadOnlyAudioPCMBuffer(unsafeRetaining: buffer)
    }

    /// Plays the rendered song from `offset`.
    private func start() {
        guard let (buffer, _, instrument) = sound else { return }
        let first = Int(offset * buffer.format.sampleRate)
        guard first < buffer.frameLength else { return finish() }
        let current = playback
        let reportEnd: @Sendable () -> Void = { [weak self] in
            Task { @MainActor in if let self, self.playback == current { self.finish() } }
        }
        perform { [weak self, now] in
            // A Mac without an output device stays silent here. The song keeps waiting and starts when a device
            // appears. Ending it instead would race through the whole playlist.
            guard $0.start(buffer, from: first, hasRoom: instrument != .soundChip, onEnd: reportEnd) else { return }
            let started = now()
            Task { @MainActor in
                guard let self, self.playback == current else { return }
                self.startedAt = started
                self.onSoundChange?(true)
            }
        }
    }

    private func finish() {
        let onEnd = onEnd
        pause()
        onEnd?()
    }

    /// The engine stops when headphones are plugged in or out. The song goes on where it was.
    private func resumeAfterDeviceChange() {
        guard sound != nil, onEnd != nil else { return }
        // Kept in `offset`, so the time without an output device doesn't count.
        offset = placeByClock
        silence()
        onSoundChange?(false)
        start()
    }

    /// Calls reach the speaker in the order they are made.
    private func perform(_ action: @escaping @Sendable (isolated Speaker) -> Void) {
        speaker.queue.async { [speaker] in speaker.assumeIsolated { action($0) } }
    }
}

/// The audio engine behind the player. It has a queue of its own, because starting and stopping takes Core Audio longer
/// than the main thread can wait without a stutter in the decorations.
private actor Speaker {
    nonisolated let queue = DispatchSerialQueue(label: "Merrylights speaker", qos: .userInitiated)
    nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }

    private let engine: AVAudioEngine
    private let node: AVAudioPlayerNode
    private let reverb = AVAudioUnitReverb()

    init(engine: AVAudioEngine, node: AVAudioPlayerNode) {
        self.engine = engine
        self.node = node
        engine.attach(node)
        engine.attach(reverb)
        reverb.loadFactoryPreset(.mediumHall)
    }

    /// How much of the sound has played since its start, or nil while the engine doesn't know. Waits for a start or stop
    /// that is under way.
    nonisolated var secondsPlayed: Double? {
        // Before the first sound, the node has no valid time and raises an exception when asked to convert it.
        guard node.isPlaying, let nodeTime = node.lastRenderTime,
            nodeTime.isSampleTimeValid || nodeTime.isHostTimeValid,
            let time = node.playerTime(forNodeTime: nodeTime)
        else { return nil }
        return Double(time.sampleTime) / time.sampleRate
    }

    func setVolume(_ level: Float) { engine.mainMixerNode.outputVolume = level }

    /// Returns false when nothing can play the sound.
    func start(
        _ buffer: AVReadOnlyAudioPCMBuffer, from first: Int, hasRoom: Bool, onEnd: @escaping @Sendable () -> Void
    ) -> Bool {
        guard let part = Self.tail(of: buffer, from: first) else { return false }
        reverb.wetDryMix = hasRoom ? 24 : 0
        do {
            try engine.connectNode(node, to: reverb, format: buffer.format)
            try engine.connectNode(reverb, to: engine.mainMixerNode, format: buffer.format)
            try engine.start()
            node.scheduleBuffer(part, completionCallbackType: .dataPlayedBack, completionHandler: onEnd)
            try node.playAudio()
            return true
        } catch {
            return false
        }
    }

    func stop() {
        node.stop()
        engine.stop()
    }

    private static func tail(of buffer: AVReadOnlyAudioPCMBuffer, from first: Int) -> AVReadOnlyAudioPCMBuffer? {
        guard first > 0 else { return buffer }
        let count = buffer.frameLength - first
        guard let part = AVAudioPCMBuffer(pcmFormat: buffer.format, frameCapacity: AVAudioFrameCount(count)),
            let target = part.floatChannelData
        else { return nil }
        part.frameLength = AVAudioFrameCount(count)
        for channel in 0..<Int(buffer.format.channelCount) {
            guard case .float(let source) = buffer.channelData(channel) else { return nil }
            source.withUnsafeBufferPointer { samples in
                guard let base = samples.baseAddress else { return }
                target[channel].update(from: base + first, count: count)
            }
        }
        return AVReadOnlyAudioPCMBuffer(unsafeRetaining: part)
    }
}
