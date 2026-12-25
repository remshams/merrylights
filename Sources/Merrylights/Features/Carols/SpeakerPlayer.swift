import AVFAudio
import MerryCore

/// Renders a score in the background, piece by piece, and plays it with some room around it.
final class SpeakerPlayer: SongPlayer {
    /// How long a piece is. Shorter ones would wake the Mac more often.
    private static let secondsOfAPiece = 2.0
    /// How many pieces wait for their turn. A busy Mac has that long to render the next one.
    private static let piecesAhead = 5

    private let engine = AVAudioEngine()
    private let node = AVAudioPlayerNode()
    private let reverb = AVAudioUnitReverb()
    /// Prepares the song if need be and then renders each piece shortly before it sounds.
    private var rendering: Task<Void, Never>?
    /// The prepared song and what it was made from. A paused song keeps it, so it can go on at once.
    private var song: (rendition: Rendition, score: Score, instrument: Instrument)?
    private var onSoundChange: (@MainActor (Bool) -> Void)?
    /// Nil while the player is paused or stopped.
    private var onEnd: (@MainActor () -> Void)?
    /// Where in the song the node started or will start, in seconds.
    private var offset = 0.0
    /// When the node started. The engine forgets its position as soon as the output device changes.
    private var startedAt: SuspendingClock.Instant?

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
        if song?.score != score || song?.instrument != instrument { song = nil }
        rendering = Task { [weak self] in
            if self?.song == nil {
                guard let rendition = try? await MusicBox(instrument: instrument).rehearse(score), !Task.isCancelled
                else { return }
                self?.song = (rendition, score, instrument)
            }
            await self?.sound()
        }
    }

    func stop() {
        pause()
        song = nil
    }

    func pause() {
        rendering?.cancel()
        rendering = nil
        onSoundChange = nil
        onEnd = nil
        startedAt = nil
        node.stop()
        engine.stop()
    }

    /// Plays the prepared song from `offset` to its end.
    private func sound() async {
        guard let rendition = song?.rendition,
            let format = AVAudioFormat(standardFormatWithSampleRate: rendition.sampleRate, channels: 2)
        else { return }
        let pieces = rendition.pieces(
            from: Int(offset * rendition.sampleRate), seconds: Self.secondsOfAPiece)
        let (stream, continuation) = AsyncStream.makeStream(of: Void.self)
        var playedPieces = stream.makeAsyncIterator()
        for (index, piece) in pieces.enumerated() {
            let buffer = await Self.render(piece, of: rendition, in: format)
            if index >= Self.piecesAhead { await playedPieces.next() }
            guard let buffer, !Task.isCancelled else { return }
            // A Mac without an output device stays silent here. The song keeps waiting and starts when a device
            // appears. Ending it instead would race through the whole playlist.
            if index == 0, (try? startEngine(format)) == nil { return }
            // Without a time, a late piece would hold back the rest of the song, and the lights would run ahead of it.
            let time = AVAudioTime(
                sampleTime: AVAudioFramePosition(piece.lowerBound - pieces[0].lowerBound), atRate: format.sampleRate)
            node.scheduleBuffer(buffer, at: time, completionCallbackType: .dataPlayedBack) { _ in continuation.yield() }
            if index == 0 {
                do { try node.playAudio() } catch { return }
                startedAt = .now
                onSoundChange?(true)
            }
        }
        for _ in pieces.suffix(Self.piecesAhead) { await playedPieces.next() }
        if !Task.isCancelled { finish() }
    }

    private func startEngine(_ format: AVAudioFormat) throws {
        try engine.connectNode(node, to: reverb, format: format)
        try engine.connectNode(reverb, to: engine.mainMixerNode, format: format)
        try engine.start()
    }

    @concurrent
    private nonisolated static func render(
        _ piece: Range<Int>, of rendition: Rendition, in format: AVAudioFormat
    ) async -> sending AVAudioPCMBuffer? {
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(piece.count)),
            let channels = buffer.floatChannelData
        else { return nil }
        buffer.frameLength = buffer.frameCapacity
        do {
            try rendition.render(
                piece, left: .init(start: channels[0], count: piece.count),
                right: .init(start: channels[1], count: piece.count))
        } catch { return nil }
        return buffer
    }

    private func finish() {
        let onEnd = onEnd
        pause()
        onEnd?()
    }

    /// The engine stops when headphones are plugged in or out. The song goes on where it was.
    private func resumeAfterDeviceChange() {
        guard song != nil, onEnd != nil else { return }
        // Kept in `offset`, so the time without an output device doesn't count.
        offset = placeByClock
        startedAt = nil
        rendering?.cancel()
        node.stop()
        onSoundChange?(false)
        rendering = Task { [weak self] in await self?.sound() }
    }
}
