import Foundation

/// Reads a Standard MIDI File, so the user can add songs of their own as they could in 1995.
enum MidiFile {
    enum Failure: Error, Equatable {
        case notMidi
        case damaged
        case noNotes
        case tooLong
    }

    private static let mostNotes = 40_000
    private static let longestSong = 10 * 60.0
    private static let percussionChannel = 9

    private struct Event {
        enum Kind {
            case on(key: Int, velocity: Int)
            case off(key: Int)
            case tempo(microsecondsPerBeat: Int)
        }
        let tick: Int
        let track: Int
        let channel: Int
        let kind: Kind
    }

    private struct Key: Hashable {
        let track: Int
        let channel: Int
        let pitch: Int
    }

    static func score(from data: Data) throws(Failure) -> Score {
        var reader = ByteReader(bytes: [UInt8](data))
        guard reader.text(4) == "MThd", let headerLength = reader.number(4), headerLength >= 6 else {
            throw .notMidi
        }
        guard reader.number(2) != nil, let trackCount = reader.number(2), let division = reader.number(2) else {
            throw .damaged
        }
        // The top bit marks SMPTE time, which music files don't use.
        guard division > 0, division < 0x8000, reader.skip(headerLength - 6) else { throw .damaged }

        var events: [Event] = []
        var track = 0
        while track < trackCount, let name = reader.text(4), let length = reader.number(4) {
            guard let body = reader.slice(length) else { throw .damaged }
            guard name == "MTrk" else { continue }
            try read(track: body, number: track, into: &events)
            track += 1
        }
        let notes = try notes(from: events, ticksPerBeat: Double(division))
        guard !notes.isEmpty else { throw .noNotes }
        return Score(notes: notes)
    }

    private static func read(track body: ByteReader, number: Int, into events: inout [Event]) throws(Failure) {
        var reader = body
        var tick = 0
        var running = 0
        while !reader.isAtEnd {
            // An event without a status byte repeats the running status and starts with its data.
            guard let delta = reader.variableNumber(), let first = reader.peek(),
                let status = first < 0x80 ? running : reader.number(1)
            else { throw .damaged }
            tick += delta
            switch status {
            case 0xFF:
                guard let kind = reader.number(1), let length = reader.variableNumber(),
                    var content = reader.slice(length)
                else { throw .damaged }
                if kind == 0x51, let tempo = content.number(3), tempo > 0 {
                    events.append(
                        Event(tick: tick, track: number, channel: 0, kind: .tempo(microsecondsPerBeat: tempo)))
                }
                if kind == 0x2F { return }
            case 0xF0, 0xF7:
                guard let length = reader.variableNumber(), reader.skip(length) else { throw .damaged }
            case 0x80..<0xF0:
                running = status
                let hasOneByte = (0xC0..<0xE0).contains(status)
                // A data byte keeps its top bit clear. One with it set is a status byte where a key or velocity belongs.
                guard let key = reader.number(1), key < 0x80, let value = hasOneByte ? 0 : reader.number(1),
                    value < 0x80
                else { throw .damaged }
                let channel = status & 0x0F
                switch status & 0xF0 {
                case 0x90 where value > 0:
                    events.append(
                        Event(tick: tick, track: number, channel: channel, kind: .on(key: key, velocity: value)))
                case 0x80, 0x90:
                    events.append(Event(tick: tick, track: number, channel: channel, kind: .off(key: key)))
                default: break
                }
            default:
                throw .damaged
            }
            guard events.count <= mostNotes * 2 else { throw .tooLong }
        }
    }

    private static func notes(from events: [Event], ticksPerBeat: Double) throws(Failure) -> [Score.Note] {
        // Enumerated, because sorting by tick alone could swap a note's end with the next one's start.
        let ordered = events.enumerated().sorted { ($0.element.tick, $0.offset) < ($1.element.tick, $1.offset) }
        var notes: [Score.Note] = []
        var sounding: [Key: (start: Double, velocity: Int)] = [:]
        var seconds = 0.0
        var lastTick = 0
        var secondsPerTick = 0.5 / ticksPerBeat

        func finish(_ key: Key) {
            guard let started = sounding.removeValue(forKey: key) else { return }
            notes.append(
                Score.Note(
                    pitch: key.pitch, start: started.start, length: max(0.05, seconds - started.start),
                    loudness: Double(started.velocity) / 127 * 0.8, isMelody: true))
        }

        for (_, event) in ordered {
            seconds += Double(event.tick - lastTick) * secondsPerTick
            lastTick = event.tick
            guard seconds <= longestSong else { throw .tooLong }
            switch event.kind {
            case .tempo(let microseconds):
                secondsPerTick = Double(microseconds) / 1_000_000 / ticksPerBeat
            case .on(let pitch, let velocity):
                // A music box has no drums.
                guard event.channel != percussionChannel else { continue }
                let key = Key(track: event.track, channel: event.channel, pitch: pitch)
                finish(key)
                sounding[key] = (seconds, velocity)
            case .off(let pitch):
                finish(Key(track: event.track, channel: event.channel, pitch: pitch))
            }
        }
        for key in Array(sounding.keys) { finish(key) }
        return notes
    }
}

/// Reads big-endian numbers and never past the end.
private struct ByteReader {
    private let bytes: ArraySlice<UInt8>
    private var position: Int

    init(bytes: [UInt8]) { self.init(bytes[...]) }

    private init(_ bytes: ArraySlice<UInt8>) {
        self.bytes = bytes
        position = bytes.startIndex
    }

    var isAtEnd: Bool { position >= bytes.endIndex }

    func peek() -> UInt8? { isAtEnd ? nil : bytes[position] }

    mutating func skip(_ count: Int) -> Bool { slice(count) != nil }

    mutating func slice(_ count: Int) -> ByteReader? {
        guard count >= 0, bytes.endIndex - position >= count else { return nil }
        defer { position += count }
        return ByteReader(bytes[position..<position + count])
    }

    mutating func number(_ count: Int) -> Int? {
        guard let part = slice(count) else { return nil }
        return part.bytes.reduce(0) { $0 << 8 | Int($1) }
    }

    mutating func text(_ count: Int) -> String? {
        slice(count).map { String(decoding: $0.bytes, as: UTF8.self) }
    }

    /// Seven bits per byte, most significant first, at most four bytes.
    mutating func variableNumber() -> Int? {
        var value = 0
        for _ in 0..<4 {
            guard let byte = number(1) else { return nil }
            value = value << 7 | (byte & 0x7F)
            if byte & 0x80 == 0 { return value }
        }
        return nil
    }
}
