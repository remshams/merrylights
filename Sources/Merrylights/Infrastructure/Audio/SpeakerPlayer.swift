import AVFAudio
import MerryCore

/// Renders a score in the background and plays it with some room around it.
final class SpeakerPlayer: SongPlayer {
    private let engine = AVAudioEngine()
    private let node = AVAudioPlayerNode()
    private let reverb = AVAudioUnitReverb()
    private var rendering: Task<Void, Never>?
    private var sound: AVAudioPCMBuffer?
    private var onEnd: (@MainActor () -> Void)?
    /// Where in the song the node started, in seconds. It is above zero after the output device changed.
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

    func play(_ score: Score, with instrument: Instrument, onEnd: @escaping @MainActor () -> Void) {
        stop()
        self.onEnd = onEnd
        reverb.wetDryMix = instrument == .soundChip ? 0 : 24
        rendering = Task { [weak self] in
            guard let sound = try? await Self.render(score, with: instrument), !Task.isCancelled else { return }
            self?.start(sound)
        }
    }

    func stop() {
        rendering?.cancel()
        rendering = nil
        onEnd = nil
        sound = nil
        startedAt = nil
        offset = 0
        playback += 1
        node.stop()
        engine.stop()
    }

    @concurrent
    private nonisolated static func render(_ score: Score, with instrument: Instrument) async throws -> MusicBox.Sound {
        try MusicBox(instrument: instrument).play(score)
    }

    private func start(_ sound: MusicBox.Sound) {
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sound.sampleRate, channels: 2),
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(sound.left.count)),
            let channels = buffer.floatChannelData
        else { return }
        buffer.frameLength = buffer.frameCapacity
        for (channel, samples) in [sound.left, sound.right].enumerated() {
            samples.withUnsafeBufferPointer { source in
                guard let base = source.baseAddress else { return }
                channels[channel].update(from: base, count: source.count)
            }
        }
        self.sound = buffer
        schedule(buffer, from: 0)
    }

    private func schedule(_ buffer: AVAudioPCMBuffer, from seconds: Double) {
        let first = AVAudioFramePosition(seconds * buffer.format.sampleRate)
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
        offset = seconds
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
        stop()
        onEnd?()
    }

    /// The engine stops when headphones are plugged in or out. The song goes on where it was.
    private func resumeAfterDeviceChange() {
        guard let sound else { return }
        // Kept in `offset`, so the time without an output device doesn't count.
        offset += startedAt.map { $0.duration(to: .now) / .seconds(1) } ?? 0
        startedAt = nil
        playback += 1
        node.stop()
        schedule(sound, from: offset)
    }
}
