import Foundation

/// The shorthand the carol book is written in.
///
/// A melody is a list of notes such as `B4:1 C#5:.5 R:1`, with the length in beats after the colon. `R` is a rest.
/// Chords look like `G:4 Am:2 N:1`, and `N` is silence. Bar lines (`|`) only help the reader.
enum CarolNotation {
    struct Tone: Equatable {
        /// Nil is a rest.
        let pitch: Int?
        let beats: Double
    }

    struct Chord: Equatable {
        /// Semitones above C, root first. Empty is silence.
        let tones: [Int]
        let beats: Double
    }

    private static let steps: [Character: Int] = ["C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11]

    /// Returns nil when any token is malformed. The tests parse every carol, so a typo fails there.
    static func melody(_ text: String) -> [Tone]? {
        parse(text) { name, beats in
            if name == "R" { return Tone(pitch: nil, beats: beats) }
            guard let octave = name.last?.wholeNumberValue, let step = semitone(name.dropLast()) else { return nil }
            return Tone(pitch: 12 * (octave + 1) + step, beats: beats)
        }
    }

    static func chords(_ text: String) -> [Chord]? {
        parse(text) { name, beats in
            if name == "N" { return Chord(tones: [], beats: beats) }
            let isMinor = name.hasSuffix("m")
            guard let root = semitone(isMinor ? name.dropLast() : name) else { return nil }
            return Chord(tones: [root, root + (isMinor ? 3 : 4), root + 7], beats: beats)
        }
    }

    private static func parse<Element>(_ text: String, element: (Substring, Double) -> Element?) -> [Element]? {
        var result: [Element] = []
        for token in text.split(whereSeparator: \.isWhitespace) where token != "|" {
            let parts = token.split(separator: ":")
            guard parts.count == 2, let beats = Double(parts[1].hasPrefix(".") ? "0" + parts[1] : parts[1]),
                let parsed = element(parts[0], beats)
            else { return nil }
            result.append(parsed)
        }
        return result
    }

    private static func semitone(_ name: Substring) -> Int? {
        guard let letter = name.first, let step = steps[letter] else { return nil }
        switch name.dropFirst() {
        case "": return step
        case "#": return step + 1
        case "b": return step - 1
        default: return nil
        }
    }
}
