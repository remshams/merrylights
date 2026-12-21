import AVFAudio
import MerryCore

/// Renders a score in the background and plays it with some room around it.
final class SpeakerPlayer: SongPlayer {
    private let engine = AVAudioEngine()
    private let node = AVAudioPlayerNode()
    private let reverb = AVAudioUnitReverb()
    private var rendering: Task<Void, Never>?
    /// The rendered song and what it was rendered from. A paused song keeps it, so it can go on at once.
    private var sound: (buffer: AVAudioPCMBuffer, score: Score, instrument: Instrument)?
    private var onSoundChange: (@MainActor (Bool) -> Void)?
    /// Nil while the player is paused or stopped.
    private var onEnd: (@MainActor () -> Void)?
    /// Where in the song the node started or will start, in seconds.
    private var offset = 0.0
    /// When the node started. The engine forgets its position as soon as the output device changes.
    private var startedAt: SuspendingClock.Instant?
    /// Goes up with each scheduled sound, so the end of a stopped one is ignored.
    private var playback = 0

    var volume = 0.5 { didSet { engine.mainMixerNode.outputVolume = Float(volume * volume) } }

    init() {
        engine.attach(node)
        engine.attach(reverb)
        reverb.loadFactoryPreset(.mediumHall)
        NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.resumeAfterDeviceChange() }
        }
    }

    var position: Double? {
        guard node.isPlaying, let nodeTime = node.lastRenderTime, let time = node.playerTime(forNodeTime: nodeTime)
        else { return nil }
        return offset + Double(time.sampleTime) / time.sampleRate
    }

    var place: Double { position ?? placeByClock }

    /// Where the song is by the clock, for when the engine has forgotten its position.
    private var placeByClock: Double { offset + (startedAt.map { $0.duration(to: .now) / .seconds(1) } ?? 0) }

    func play(
        _ score: Score, with instrument: Instrument, from seconds: Double,
        onSoundChange: @escaping @MainActor (Bool) -> Void, onEnd: @escaping @MainActor () -> Void
    ) {
        pause()
        offset = seconds
        self.onSoundChange = onSoundChange
        self.onEnd = onEnd
        reverb.wetDryMix = instrument == .soundChip ? 0 : 24
        if let sound, sound.score == score, sound.instrument == instrument {
            return schedule(sound.buffer)
        }
        sound = nil
        rendering = Task { [weak self] in
            guard let rendered = try? await Self.render(score, with: instrument), !Task.isCancelled,
                let self, let buffer = Self.buffer(of: rendered)
            else { return }
            sound = (buffer, score, instrument)
            schedule(buffer)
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
        startedAt = nil
        playback += 1
        node.stop()
        engine.stop()
    }

    @concurrent
    private nonisolated static func render(_ score: Score, with instrument: Instrument) async throws -> MusicBox.Sound {
        try MusicBox(instrument: instrument).play(score)
    }

    private static func buffer(of sound: MusicBox.Sound) -> AVAudioPCMBuffer? {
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
        return buffer
    }

    /// Plays the rendered song from `offset`.
    private func schedule(_ buffer: AVAudioPCMBuffer) {
        let first = AVAudioFramePosition(offset * buffer.format.sampleRate)
        let remaining = AVAudioFramePosition(buffer.frameLength) - first
        guard remaining > 0, let part = Self.tail(of: buffer, from: Int(first)) else { return finish() }
        do {
            try engine.connectNode(node, to: reverb, format: buffer.format)
            try engine.connectNode(reverb, to: engine.mainMixerNode, format: buffer.format)
            try engine.start()
        } catch {
            // A Mac without an output device stays silent here. The song keeps waiting and starts when a device
            // appears. Ending it instead would race through the whole playlist.
            return
        }
        playback += 1
        let current = playback
        node.scheduleBuffer(part, completionCallbackType: .dataPlayedBack) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.playback == current else { return }
                self.finish()
            }
        }
        do { try node.playAudio() } catch { return }
        startedAt = .now
        onSoundChange?(true)
    }

    private static func tail(of buffer: AVAudioPCMBuffer, from first: Int) -> AVAudioPCMBuffer? {
        guard first > 0 else { return buffer }
        let count = Int(buffer.frameLength) - first
        guard let part = AVAudioPCMBuffer(pcmFormat: buffer.format, frameCapacity: AVAudioFrameCount(count)),
            let source = buffer.floatChannelData, let target = part.floatChannelData
        else { return nil }
        part.frameLength = AVAudioFrameCount(count)
        for channel in 0..<Int(buffer.format.channelCount) {
            target[channel].update(from: source[channel] + first, count: count)
        }
        return part
    }

    private func finish() {
        let onEnd = onEnd
        pause()
        onEnd?()
    }

    /// The engine stops when headphones are plugged in or out. The song goes on where it was.
    private func resumeAfterDeviceChange() {
        guard let sound, onEnd != nil else { return }
        // Kept in `offset`, so the time without an output device doesn't count.
        offset = placeByClock
        startedAt = nil
        playback += 1
        node.stop()
        onSoundChange?(false)
        schedule(sound.buffer)
    }
}
