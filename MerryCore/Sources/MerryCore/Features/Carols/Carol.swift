import Foundation

/// A carol from the built-in book. Every tune is in the public domain.
public struct Carol: Identifiable, Sendable {
    public enum ID: String, CaseIterable, Codable, Sendable {
        case jingleBells, silentNight, deckTheHalls, weWishYou, oChristmasTree, joyToTheWorld
        case godRestYe, goodKingWenceslas, carolOfTheBells, oComeAllYeFaithful, harkTheHerald, angelsWeHaveHeard
        case awayInAManger, oLittleTown, itCameUpon, dingDong, weThreeKings
        case oDuFroehliche, ihrKinderlein, alleJahreWieder, leiseRieselt, morgenKinder
        case klingGloeckchen, esIstEinRos, suesserDieGlocken, lasstUnsFroh, tochterZion
        case machtHochDieTuer, kommetIhrHirten, morgenKommtDerWeihnachtsmann, froehlicheWeihnacht
        case amWeihnachtsbaum, derChristbaum, vomHimmelHoch, vomHimmelHochOEngel, mariaDurchEinDornwald
        case esKommtEinSchiff, oHeilandReiss, josephLieber, zuBethlehemGeboren, stillStillStill
        case wasSollDasBedeuten, aufDemBerge, derHeilandIstGeboren, freuDichErd, lobtGott, inDulciJubilo
        case ichStehAnDeinerKrippen, alsIchBeiMeinenSchafen, esWirdScho, wachetAuf
        case auldLangSyne, blueDanube, radetzkyMarch, odeToJoy, champagneGalop, fledermausWaltz, desJahresLetzteStunde
        case merryWidowWaltz, aGuidNewYear, nunDanket, theOldYear, berlinerLuft, canCan

        /// The occasions on which the carol plays by itself. The main one comes first.
        var occasions: [Occasion] {
            switch self {
            // The tune is older than its Christmas words. The Welsh sang it at New Year.
            case .deckTheHalls: [.christmas, .newYear]
            case .auldLangSyne, .blueDanube, .radetzkyMarch, .odeToJoy, .champagneGalop, .fledermausWaltz,
                .desJahresLetzteStunde, .merryWidowWaltz, .aGuidNewYear, .nunDanket, .theOldYear,
                .berlinerLuft, .canCan:
                [.newYear]
            default: [.christmas]
            }
        }
    }

    public let id: ID
    public let title: String
    /// Where the tune comes from, for the curious.
    public let origin: String
    let beatsPerMinute: Double
    let melody: String
    let chords: String

    static func named(_ id: ID) -> Carol { CarolBook.carol(id) }

    /// The tune twice, with a bass note on each chord and a rolling accompaniment under it.
    public var score: Score {
        let beat = 60 / beatsPerMinute
        let tones = CarolNotation.melody(melody) ?? []
        let harmony = CarolNotation.chords(chords) ?? []
        let verse = tones.reduce(0) { $0 + $1.beats } * beat
        var notes: [Score.Note] = []
        for round in 0..<2 {
            var time = Double(round) * verse
            for tone in tones {
                if let pitch = tone.pitch {
                    // The music box plays an octave above the written voice.
                    notes.append(
                        .init(
                            pitch: pitch + 12, start: time, length: tone.beats * beat, loudness: 0.85, isMelody: true))
                }
                time += tone.beats * beat
            }
            time = Double(round) * verse
            for chord in harmony {
                notes += accompaniment(for: chord, from: time, beat: beat)
                time += chord.beats * beat
            }
        }
        return Score(notes: notes)
    }

    private func accompaniment(for chord: CarolNotation.Chord, from start: Double, beat: Double) -> [Score.Note] {
        guard let root = chord.tones.first else { return [] }
        var notes = [
            Score.Note(
                pitch: 48 + root % 12, start: start, length: chord.beats * beat, loudness: 0.5, isMelody: false)
        ]
        // Fifth, third, fifth, octave: one soft tone per beat after the bass, kept within the octave above middle C.
        let roll = [chord.tones[2], chord.tones[1], chord.tones[2], root]
        for index in 1..<max(1, Int(chord.beats)) {
            notes.append(
                .init(
                    pitch: 60 + roll[(index - 1) % roll.count] % 12, start: start + Double(index) * beat,
                    length: beat, loudness: 0.28, isMelody: false))
        }
        return notes
    }
}
