// swiftlint:disable file_length - The file is song data and grows with each carol. The user approved the exception.

/// The built-in songs, transcribed by hand from their melodies, with chords of our own.
///
/// Every tune is in the public domain in Germany and the US: whoever wrote the music, or words together with it,
/// died more than 70 years ago, and the tune was in print before 1931. "Der Heiland ist geboren" goes by its
/// manuscript of about 1780 instead.
enum CarolBook {
    static func carol(_ id: Carol.ID) -> Carol {
        switch id {
        case .jingleBells: jingleBells
        case .silentNight: silentNight
        case .deckTheHalls: deckTheHalls
        case .weWishYou: weWishYou
        case .oChristmasTree: oChristmasTree
        case .joyToTheWorld: joyToTheWorld
        case .godRestYe: godRestYe
        case .goodKingWenceslas: goodKingWenceslas
        case .carolOfTheBells: carolOfTheBells
        case .oComeAllYeFaithful: oComeAllYeFaithful
        case .harkTheHerald: harkTheHerald
        case .angelsWeHaveHeard: angelsWeHaveHeard
        case .awayInAManger: awayInAManger
        case .oLittleTown: oLittleTown
        case .itCameUpon: itCameUpon
        case .dingDong: dingDong
        case .weThreeKings: weThreeKings
        case .oDuFroehliche: oDuFroehliche
        case .ihrKinderlein: ihrKinderlein
        case .alleJahreWieder: alleJahreWieder
        case .leiseRieselt: leiseRieselt
        case .morgenKinder: morgenKinder
        case .klingGloeckchen: klingGloeckchen
        case .esIstEinRos: esIstEinRos
        case .suesserDieGlocken: suesserDieGlocken
        case .lasstUnsFroh: lasstUnsFroh
        case .tochterZion: tochterZion
        case .machtHochDieTuer: machtHochDieTuer
        case .kommetIhrHirten: kommetIhrHirten
        case .morgenKommtDerWeihnachtsmann: morgenKommtDerWeihnachtsmann
        case .froehlicheWeihnacht: froehlicheWeihnacht
        case .amWeihnachtsbaum: amWeihnachtsbaum
        case .derChristbaum: derChristbaum
        case .vomHimmelHoch: vomHimmelHoch
        case .vomHimmelHochOEngel: vomHimmelHochOEngel
        case .mariaDurchEinDornwald: mariaDurchEinDornwald
        case .esKommtEinSchiff: esKommtEinSchiff
        case .oHeilandReiss: oHeilandReiss
        case .josephLieber: josephLieber
        case .zuBethlehemGeboren: zuBethlehemGeboren
        case .stillStillStill: stillStillStill
        case .wasSollDasBedeuten: wasSollDasBedeuten
        case .aufDemBerge: aufDemBerge
        case .derHeilandIstGeboren: derHeilandIstGeboren
        case .freuDichErd: freuDichErd
        case .lobtGott: lobtGott
        case .inDulciJubilo: inDulciJubilo
        case .ichStehAnDeinerKrippen: ichStehAnDeinerKrippen
        case .alsIchBeiMeinenSchafen: alsIchBeiMeinenSchafen
        case .esWirdScho: esWirdScho
        case .wachetAuf: wachetAuf
        case .auldLangSyne: auldLangSyne
        case .blueDanube: blueDanube
        case .radetzkyMarch: radetzkyMarch
        case .odeToJoy: odeToJoy
        case .champagneGalop: champagneGalop
        case .fledermausWaltz: fledermausWaltz
        case .desJahresLetzteStunde: desJahresLetzteStunde
        case .merryWidowWaltz: merryWidowWaltz
        case .aGuidNewYear: aGuidNewYear
        case .nunDanket: nunDanket
        case .theOldYear: theOldYear
        case .berlinerLuft: berlinerLuft
        case .canCan: canCan
        }
    }

    static let jingleBells = Carol(
        id: .jingleBells, title: "Jingle Bells", origin: "James Lord Pierpont, 1857", beatsPerMinute: 200,
        melody: """
            D4:1 B4:1 A4:1 G4:1 | D4:3 D4:.5 D4:.5 | D4:1 B4:1 A4:1 G4:1 | E4:4
            E4:1 C5:1 B4:1 A4:1 | F#4:4 | D5:1 D5:1 C5:1 A4:1 | B4:4
            D4:1 B4:1 A4:1 G4:1 | D4:4 | D4:1 B4:1 A4:1 G4:1 | E4:3 E4:1
            E4:1 C5:1 B4:1 A4:1 | D5:1 D5:1 D5:1 D5:1 | E5:1 D5:1 C5:1 A4:1 | G4:2 D5:2
            B4:1 B4:1 B4:2 | B4:1 B4:1 B4:2 | B4:1 D5:1 G4:1.5 A4:.5 | B4:4
            C5:1 C5:1 C5:1.5 C5:.5 | C5:1 B4:1 B4:1 B4:.5 B4:.5 | B4:1 A4:1 A4:1 B4:1 | A4:2 D5:2
            B4:1 B4:1 B4:2 | B4:1 B4:1 B4:2 | B4:1 D5:1 G4:1.5 A4:.5 | B4:4
            C5:1 C5:1 C5:1.5 C5:.5 | C5:1 B4:1 B4:1 B4:.5 B4:.5 | D5:1 D5:1 C5:1 A4:1 | G4:4
            """,
        chords: """
            G:4 G:4 G:4 C:4 | Am:4 D:4 D:4 G:4 | G:4 G:4 G:4 C:4 | Am:4 D:4 D:4 G:4
            G:4 G:4 G:4 G:4 | C:4 G:4 A:4 D:4 | G:4 G:4 G:4 G:4 | C:4 G:4 D:4 G:4
            """)

    static let silentNight = Carol(
        id: .silentNight, title: "Silent Night", origin: "Franz Xaver Gruber, 1818", beatsPerMinute: 84,
        melody: """
            G4:1.5 A4:.5 G4:1 | E4:3 | G4:1.5 A4:.5 G4:1 | E4:3 | D5:2 D5:1 | B4:3 | C5:2 C5:1 | G4:3
            A4:2 A4:1 | C5:1.5 B4:.5 A4:1 | G4:1.5 A4:.5 G4:1 | E4:3
            A4:2 A4:1 | C5:1.5 B4:.5 A4:1 | G4:1.5 A4:.5 G4:1 | E4:3
            D5:2 D5:1 | F5:1.5 D5:.5 B4:1 | C5:3 | E5:3 | C5:1 G4:1 E4:1 | G4:1.5 F4:.5 D4:1 | C4:3 | C4:3
            """,
        chords: """
            C:3 C:3 C:3 C:3 G:3 G:3 C:3 C:3 | F:3 F:3 C:3 C:3 F:3 F:3 C:3 C:3 | G:3 G:3 C:3 C:3 C:3 G:3 C:3 C:3
            """)

    static let deckTheHalls = Carol(
        id: .deckTheHalls, title: "Deck the Halls", origin: "Welsh traditional, 16th century", beatsPerMinute: 176,
        melody: """
            C5:1.5 Bb4:.5 A4:1 G4:1 | F4:1 G4:1 A4:1 F4:1
            G4:.5 A4:.5 Bb4:.5 G4:.5 A4:1.5 G4:.5 | F4:1 E4:1 F4:2
            C5:1.5 Bb4:.5 A4:1 G4:1 | F4:1 G4:1 A4:1 F4:1
            G4:.5 A4:.5 Bb4:.5 G4:.5 A4:1.5 G4:.5 | F4:1 E4:1 F4:2
            G4:1.5 A4:.5 Bb4:1 G4:1 | A4:1.5 Bb4:.5 C5:1 G4:1
            A4:.5 B4:.5 C5:1 D5:.5 E5:.5 F5:1 | E5:1 D5:1 C5:2
            C5:1.5 Bb4:.5 A4:1 G4:1 | F4:1 G4:1 A4:1 F4:1
            D5:.5 D5:.5 D5:.5 D5:.5 C5:1.5 Bb4:.5 | A4:1 G4:1 F4:2
            """,
        chords: """
            F:4 F:4 C:2 F:2 C:2 F:2 | F:4 F:4 C:2 F:2 C:2 F:2 | C:4 F:4 Am:2 Dm:2 G:2 C:2 | F:4 F:4 Bb:2 F:2 C:2 F:2
            """)

    static let weWishYou = Carol(
        id: .weWishYou, title: "We Wish You a Merry Christmas", origin: "English traditional", beatsPerMinute: 168,
        melody: """
            R:2 D4:1 | G4:1 G4:.5 A4:.5 G4:.5 F#4:.5 | E4:1 E4:1 E4:1 | A4:1 A4:.5 B4:.5 A4:.5 G4:.5
            F#4:1 D4:1 D4:1 | B4:1 B4:.5 C5:.5 B4:.5 A4:.5 | G4:1 E4:1 D4:.5 D4:.5 | E4:1 A4:1 F#4:1 | G4:2 D4:1
            G4:1 G4:1 G4:1 | F#4:2 F#4:1 | G4:1 F#4:1 E4:1 | D4:2 A4:1
            B4:1 A4:1 G4:1 | D5:1 D4:1 D4:.5 D4:.5 | E4:1 A4:1 F#4:1 | G4:3
            """,
        chords: """
            N:3 G:3 C:3 A:3 D:3 B:3 Em:3 C:1 D:2 G:3 | G:3 D:3 A:3 D:3 G:3 G:3 C:1 D:2 G:3
            """)

    static let oChristmasTree = Carol(
        id: .oChristmasTree, title: "O Christmas Tree", origin: "German traditional, 16th century",
        beatsPerMinute: 104,
        melody: """
            R:2 C4:1 | F4:.75 F4:.25 F4:1 G4:1 | A4:.75 A4:.25 A4:1.5 A4:.5 | G4:.5 A4:.5 Bb4:1 E4:1
            G4:1 F4:1 C4:1 | F4:.75 F4:.25 F4:1 G4:1 | A4:.75 A4:.25 A4:1.5 A4:.5 | G4:.5 A4:.5 Bb4:1 E4:1
            G4:1 F4:1.5 C5:.5 | C5:.5 A4:.5 D5:1.5 C5:.5 | C5:.5 Bb4:.5 Bb4:1.5 Bb4:.5
            Bb4:.5 G4:.5 C5:1.5 Bb4:.5 | Bb4:.5 A4:.5 A4:1 C4:1
            F4:.75 F4:.25 F4:1 G4:1 | A4:.75 A4:.25 A4:1.5 A4:.5 | G4:.5 A4:.5 Bb4:1 E4:1 | G4:1 F4:2
            """,
        chords: """
            N:3 F:3 F:3 C:3 C:1 F:2 | F:3 F:3 C:3 C:1 F:2 | F:1 Bb:2 Gm:3 C:3 F:3 | F:3 F:3 C:3 C:1 F:2
            """)

    static let joyToTheWorld = Carol(
        id: .joyToTheWorld, title: "Joy to the World", origin: "Lowell Mason, 1839", beatsPerMinute: 160,
        melody: """
            D5:2 C#5:1.5 B4:.5 | A4:3 G4:1 | F#4:2 E4:2 | D4:3 A4:1 | B4:3 B4:1 | C#5:3 C#5:1 | D5:3 D5:1
            D5:1 C#5:1 B4:1 A4:1 | A4:1.5 G4:.5 F#4:1 D5:1 | D5:1 C#5:1 B4:1 A4:1 | A4:1.5 G4:.5 F#4:1 F#4:1
            F#4:1 F#4:1 F#4:1 F#4:.5 G4:.5 | A4:3 G4:.5 F#4:.5 | E4:1 E4:1 E4:1 E4:.5 F#4:.5 | G4:3 F#4:.5 E4:.5
            D4:1 D5:2 B4:1 | A4:1.5 G4:.5 F#4:1 G4:1 | F#4:2 E4:2 | D4:4
            """,
        chords: """
            D:4 D:4 D:2 A:2 D:4 G:4 A:4 D:4 | D:4 D:4 D:4 D:4 | D:4 D:4 A:4 A:4 | D:3 G:1 D:4 D:2 A:2 D:4
            """)

    static let godRestYe = Carol(
        id: .godRestYe, title: "God Rest Ye Merry, Gentlemen", origin: "English traditional, 16th century",
        beatsPerMinute: 168,
        melody: """
            R:3 E4:1 | E4:1 B4:1 B4:1 A4:1 | G4:1 F#4:1 E4:1 D4:1 | E4:1 F#4:1 G4:1 A4:1 | B4:3 E4:1
            E4:1 B4:1 B4:1 A4:1 | G4:1 F#4:1 E4:1 D4:1 | E4:1 F#4:1 G4:1 A4:1 | B4:3 B4:1
            C5:1 A4:1 B4:1 C5:1 | D5:1 E5:1 B4:1 A4:1 | G4:1 E4:1 F#4:1 G4:1 | A4:2 G4:1 A4:1
            B4:2 C5:1 B4:1 | B4:1 A4:1 G4:1 F#4:1 | E4:2 G4:.5 F#4:.5 E4:1 | A4:2 G4:1 A4:1
            B4:1 C5:1 D5:1 E5:1 | B4:1 A4:1 G4:1 F#4:1 | E4:4
            """,
        chords: """
            N:4 Em:4 Em:2 G:2 Em:2 Am:2 Em:4 | Em:4 Em:2 G:2 Em:2 Am:2 Em:4 | Am:4 G:4 C:4 D:4
            G:4 Em:2 B:2 Em:4 D:4 | G:4 Em:2 B:2 Em:4
            """)

    static let goodKingWenceslas = Carol(
        id: .goodKingWenceslas, title: "Good King Wenceslas", origin: "Tempus adest floridum, 13th century",
        beatsPerMinute: 176,
        melody: """
            G4:1 G4:1 G4:1 A4:1 | G4:1 G4:1 D4:2 | E4:1 D4:1 E4:1 F#4:1 | G4:2 G4:2
            G4:1 G4:1 G4:1 A4:1 | G4:1 G4:1 D4:2 | E4:1 D4:1 E4:1 F#4:1 | G4:2 G4:2
            D5:1 C5:1 B4:1 A4:1 | B4:1 A4:1 G4:2 | E4:1 D4:1 E4:1 F#4:1 | G4:2 G4:2
            D4:1 D4:1 E4:1 F#4:1 | G4:1 G4:1 A4:2 | D5:1 C5:1 B4:1 A4:1 | G4:2 C5:2 | G4:4
            """,
        chords: """
            G:4 G:2 D:2 C:2 D:2 G:4 | G:4 G:2 D:2 C:2 D:2 G:4 | G:4 G:4 C:2 D:2 G:4 | D:4 G:2 D:2 G:4 G:2 C:2 G:4
            """)

    static let carolOfTheBells = Carol(
        id: .carolOfTheBells, title: "Carol of the Bells", origin: "Mykola Leontovych, 1916", beatsPerMinute: 168,
        melody: """
            Bb4:1 A4:.5 Bb4:.5 G4:1 | Bb4:1 A4:.5 Bb4:.5 G4:1 | Bb4:1 A4:.5 Bb4:.5 G4:1 | Bb4:1 A4:.5 Bb4:.5 G4:1
            Bb4:1 A4:.5 Bb4:.5 G4:1 | Bb4:1 A4:.5 Bb4:.5 G4:1 | Bb4:1 A4:.5 Bb4:.5 G4:1 | Bb4:1 A4:.5 Bb4:.5 G4:1
            D5:1 C5:.5 D5:.5 Bb4:1 | D5:1 C5:.5 D5:.5 Bb4:1 | D5:1 C5:.5 D5:.5 Bb4:1 | D5:1 C5:.5 D5:.5 Bb4:1
            G5:1 F5:.5 G5:.5 D5:1 | G5:1 F5:.5 G5:.5 D5:1 | G5:1 F5:.5 G5:.5 D5:1 | G5:1 F5:.5 G5:.5 D5:1
            Bb4:1 A4:.5 Bb4:.5 G4:1 | Bb4:1 A4:.5 Bb4:.5 G4:1 | Bb4:1 A4:.5 Bb4:.5 G4:1 | G4:3
            """,
        chords: """
            N:3 N:3 N:3 N:3 | Gm:3 F:3 Eb:3 D:3 | Gm:3 F:3 Eb:3 Gm:3 | Eb:3 Bb:3 Cm:3 D:3 | Gm:3 Cm:3 D:3 Gm:3
            """)

    static let oComeAllYeFaithful = Carol(
        id: .oComeAllYeFaithful, title: "O Come, All Ye Faithful", origin: "John Francis Wade, 1751",
        beatsPerMinute: 126,
        melody: """
            R:3 G4:1 | G4:2 D4:1 G4:1 | A4:2 D4:2 | B4:1 A4:1 B4:1 C5:1 | B4:2 A4:1 G4:1
            G4:2 F#4:1 E4:1 | F#4:1 G4:1 A4:1 B4:1 | F#4:2 E4:1.5 D4:.5 | D4:4
            D5:2 C5:1 B4:1 | C5:2 B4:2 | A4:1 B4:1 G4:1 A4:1 | F#4:1.5 E4:.5 D4:1 G4:1
            G4:1 F#4:1 G4:1 A4:1 | G4:2 D4:1 B4:1 | B4:1 A4:1 B4:1 C5:1 | B4:2 A4:1 B4:1
            C5:1 B4:1 A4:1 G4:1 | F#4:2 G4:1 C5:1 | B4:2 A4:1.5 G4:.5 | G4:4
            """,
        chords: """
            N:4 G:4 D:4 G:4 G:4 | Em:4 D:4 D:2 A:2 D:4 | G:4 C:2 G:2 D:4 D:4 | G:4 G:4 G:4 G:4 | C:2 Am:2 D:4 G:2 D:2 G:4
            """)

    static let harkTheHerald = Carol(
        id: .harkTheHerald, title: "Hark! The Herald Angels Sing", origin: "Felix Mendelssohn, 1840",
        beatsPerMinute: 138,
        melody: """
            D4:1 G4:1 G4:1.5 F#4:.5 | G4:1 B4:1 B4:1 A4:1 | D5:1 D5:1 D5:1.5 C5:.5 | B4:1 A4:1 B4:2
            D4:1 G4:1 G4:1.5 F#4:.5 | G4:1 B4:1 B4:1 A4:1 | D5:1 A4:1 A4:1.5 F#4:.5 | F#4:1 E4:1 D4:2
            D5:1 D5:1 D5:1 G4:1 | C5:1 B4:1 B4:1 A4:1 | D5:1 D5:1 D5:1 G4:1 | C5:1 B4:1 B4:1 A4:1
            E5:1 E5:1 E5:1 D5:1 | C5:1 B4:1 C5:2 | A4:1 B4:.5 C5:.5 D5:1.5 G4:.5 | G4:1 A4:1 B4:2
            E5:1.5 E5:.5 E5:1 D5:1 | C5:1 B4:1 C5:2 | A4:1 B4:.5 C5:.5 D5:1.5 G4:.5 | G4:1 A4:1 G4:2
            """,
        chords: """
            G:4 G:3 D:1 G:4 G:1 D:1 G:2 | G:4 G:3 D:1 D:4 A:2 D:2 | G:4 D:1 G:2 D:1 G:4 D:1 G:2 D:1
            C:4 Am:4 D:2 G:2 G:1 D:1 G:2 | C:4 Am:4 D:2 G:2 G:1 D:1 G:2
            """)

    static let angelsWeHaveHeard = Carol(
        id: .angelsWeHaveHeard, title: "Angels We Have Heard on High", origin: "French traditional, 18th century",
        beatsPerMinute: 160,
        melody: """
            A4:1 A4:1 A4:1 C5:1 | C5:1.5 Bb4:.5 A4:2 | A4:1 G4:1 A4:1 C5:1 | A4:1.5 G4:.5 F4:2
            A4:1 A4:1 A4:1 C5:1 | C5:1.5 Bb4:.5 A4:2 | A4:1 G4:1 A4:1 C5:1 | A4:1.5 G4:.5 F4:2
            C5:2 D5:.5 C5:.5 Bb4:.5 A4:.5 | Bb4:2 C5:.5 Bb4:.5 A4:.5 G4:.5 | A4:2 Bb4:.5 A4:.5 G4:.5 F4:.5
            G4:1.5 C4:.5 C4:2 | F4:1 G4:1 A4:1 Bb4:1 | A4:2 G4:2
            C5:2 D5:.5 C5:.5 Bb4:.5 A4:.5 | Bb4:2 C5:.5 Bb4:.5 A4:.5 G4:.5 | A4:2 Bb4:.5 A4:.5 G4:.5 F4:.5
            G4:1.5 C4:.5 C4:2 | F4:1 G4:1 A4:1 Bb4:1 | A4:2 G4:2 | F4:4
            """,
        chords: """
            F:4 F:4 F:4 C:2 F:2 | F:4 F:4 F:4 C:2 F:2 | F:4 Gm:4 F:2 Dm:2 C:4 F:2 Bb:2 F:2 C:2
            F:4 Gm:4 F:2 Dm:2 C:4 F:2 Bb:2 F:2 C:2 F:4
            """)

    static let awayInAManger = Carol(
        id: .awayInAManger, title: "Away in a Manger", origin: "James R. Murray, 1887", beatsPerMinute: 112,
        melody: """
            R:2 C5:1 | C5:1.5 Bb4:.5 A4:1 | A4:1.5 G4:.5 F4:1 | F4:1 E4:1 D4:1 | C4:2 C4:1 | C4:1.5 D4:.5 C4:1
            C4:1 G4:1 E4:1 | D4:1 C4:1 F4:1 | A4:2 C5:1 | C5:1.5 Bb4:.5 A4:1 | A4:1.5 G4:.5 F4:1 | F4:1 E4:1 D4:1
            C4:2 C4:1 | Bb4:1.5 A4:.5 G4:1 | A4:1 G4:1 F4:1 | G4:1 D4:1 E4:1 | F4:3
            """,
        chords: """
            N:2 F:1 F:3 F:3 Bb:3 F:3 | C:3 C:3 Bb:1 F:2 F:3 | F:3 F:3 Bb:3 C:3 | Gm:2 C:1 F:3 Gm:2 C:1 F:3
            """)

    static let oLittleTown = Carol(
        id: .oLittleTown, title: "O Little Town of Bethlehem", origin: "Lewis Redner, 1868", beatsPerMinute: 92,
        melody: """
            R:3 B4:1 | B4:1 B4:1 A#4:1 B4:1 | D5:1 C5:1 E4:1 A4:1 | G4:1 F#4:.5 G4:.5 A4:1 D4:1 | B4:3 B4:1
            B4:1 B4:1 E5:1 D5:1 | D5:1 C5:1 E4:1 A4:1 | G4:1 F#4:.5 G4:.5 B4:1 A4:1 | G4:3 B4:1 | B4:1 B4:1 A4:1 G4:1
            F#4:2 F#4:1 F#4:1 | E4:1 F#4:1 G4:1 A4:1 | B4:3 B4:1 | B4:1 B4:1 A#4:1 B4:1 | D5:1 C5:1 E4:1 E5:1
            D5:1 G4:1 B4:1.5 A4:.5 | G4:4
            """,
        chords: """
            N:3 G:1 G:4 G:1 Am:3 G:2 D:2 G:4 | Em:3 G:1 Am:4 G:3 D:1 G:4 | Em:4 B:4 Em:3 Am:1 B:4
            G:4 G:1 Am:3 G:3 D:1 G:4
            """)

    static let itCameUpon = Carol(
        id: .itCameUpon, title: "It Came Upon the Midnight Clear", origin: "Richard Storrs Willis, 1850",
        beatsPerMinute: 162,
        melody: """
            R:4 R:1 F4:1 | D5:2 A4:1 C5:1 Bb4:1 G4:1 | F4:2 G4:1 F4:2 F4:1 | G4:1 A4:1 Bb4:1 Bb4:1 C5:1 D5:1
            C5:5 F4:1 | D5:2 A4:1 C5:1 Bb4:1 G4:1 | F4:2 G4:1 F4:2 F4:1 | G4:2 G4:1 A4:1 G4:1 F4:1 | Bb4:5 D5:1
            D5:2 D4:1 D4:1 E4:1 F#4:1 | G4:2 A4:1 Bb4:2 D5:1 | C5:1 Bb4:1 A4:1 G4:1 A4:1 G4:1 | F4:5 F4:1
            D5:2 A4:1 C5:1 Bb4:1 G4:1 | F4:2 G4:1 F4:2 F4:1 | G4:2 G4:1 A4:1 G4:1 F4:1 | Bb4:6
            """,
        chords: """
            N:5 Bb:1 Bb:3 Eb:3 Bb:3 Bb:3 Eb:3 Gm:3 F:3 F:3 | Bb:3 Eb:3 Bb:3 Bb:3 Cm:3 F:3 Bb:3 Bb:3
            D:3 D:3 Gm:3 Gm:3 F:3 C:3 F:3 F:3 | Bb:3 Eb:3 Bb:3 Bb:3 Cm:3 F:3 Bb:3 Bb:3
            """)

    static let dingDong = Carol(
        id: .dingDong, title: "Ding Dong Merrily on High", origin: "Thoinot Arbeau, 1589", beatsPerMinute: 168,
        melody: """
            Bb4:1 Bb4:1 C5:.5 Bb4:.5 A4:.5 G4:.5 | F4:3 F4:1 | G4:1 Bb4:1 Bb4:1 A4:1 | Bb4:2 Bb4:2
            Bb4:1 Bb4:1 C5:.5 Bb4:.5 A4:.5 G4:.5 | F4:3 F4:1 | G4:1 Bb4:1 Bb4:1 A4:1 | Bb4:2 Bb4:2
            F5:1.5 Eb5:.5 D5:.5 Eb5:.5 F5:.5 D5:.5 | Eb5:1.5 D5:.5 C5:.5 D5:.5 Eb5:.5 C5:.5
            D5:1.5 C5:.5 Bb4:.5 C5:.5 D5:.5 Bb4:.5 | C5:1.5 Bb4:.5 A4:.5 Bb4:.5 C5:.5 A4:.5
            Bb4:1.5 A4:.5 G4:.5 A4:.5 Bb4:.5 G4:.5 | A4:1.5 G4:.5 F4:1 F4:1 | G4:1 Bb4:1 Bb4:1 A4:1 | Bb4:2 Bb4:2
            F5:1.5 Eb5:.5 D5:.5 Eb5:.5 F5:.5 D5:.5 | Eb5:1.5 D5:.5 C5:.5 D5:.5 Eb5:.5 C5:.5
            D5:1.5 C5:.5 Bb4:.5 C5:.5 D5:.5 Bb4:.5 | C5:1.5 Bb4:.5 A4:.5 Bb4:.5 C5:.5 A4:.5
            Bb4:1.5 A4:.5 G4:.5 A4:.5 Bb4:.5 G4:.5 | A4:1.5 G4:.5 F4:1 F4:1 | G4:1 Bb4:1 Bb4:1 A4:1 | Bb4:2 Bb4:2
            """,
        chords: """
            Bb:2 Cm:1 F:1 F:3 Bb:1 Eb:1 Gm:1 F:2 Bb:4 | Bb:2 Cm:1 F:1 F:3 Bb:1 Eb:1 Gm:1 F:2 Bb:4 | Bb:4 Eb:4 Bb:4 F:4
            Gm:4 F:3 Bb:1 Eb:1 Gm:1 F:2 Bb:4 | Bb:4 Eb:4 Bb:4 F:4 | Gm:4 F:3 Bb:1 Eb:1 Gm:1 F:2 Bb:4
            """)

    static let weThreeKings = Carol(
        id: .weThreeKings, title: "We Three Kings", origin: "John Henry Hopkins Jr., 1857", beatsPerMinute: 184,
        melody: """
            B4:2 A4:1 | G4:2 E4:1 | F#4:1 G4:1 F#4:1 | E4:2 R:1 | B4:2 A4:1 | G4:2 E4:1 | F#4:1 G4:1 F#4:1 | E4:2 R:1
            G4:2 G4:1 | A4:2 A4:1 | B4:2 B4:1 | D5:1 C5:1 B4:1 | A4:1 B4:1 A4:1 | G4:2 F#4:1 | E4:2 R:1 | F#4:2 A4:1
            G4:2 G4:1 | G4:2 D4:1 | G4:2 E4:1 | G4:2 R:1 | G4:2 G4:1 | G4:2 D4:1 | G4:2 E4:1 | G4:2 R:1 | G4:2 G4:1
            A4:2 B4:1 | C5:2 B4:1 | A4:2 B4:1 | G4:2 G4:1 | G4:2 D4:1 | G4:2 E4:1 | G4:3
            """,
        chords: """
            Em:3 Em:3 B:3 Em:3 | Em:3 Em:3 B:3 Em:3 | Em:3 D:3 G:3 G:3 Am:3 Em:2 B:1 Em:3 D:3 | G:3 G:3 C:3 G:3
            G:3 G:3 C:3 G:3 | Em:3 D:2 G:1 C:2 G:1 D:2 G:1 | G:2 C:1 G:3 C:3 G:3
            """)

    static let oDuFroehliche = Carol(
        id: .oDuFroehliche, title: "O du fröhliche", origin: "Sicilian Mariners' Hymn, 1792", beatsPerMinute: 120,
        melody: """
            G4:2 A4:2 | G4:1.5 F4:.5 E4:1 F4:1 | G4:2 A4:2 | G4:1.5 F4:.5 E4:1 F4:1 | G4:2 G4:2 | A4:2 B4:1 C5:1
            B4:2 A4:2 | G4:4 | D4:1.5 E4:.5 D4:1 E4:1 | F4:1.5 G4:.5 F4:2 | E4:1.5 F4:.5 E4:1 F4:1 | G4:1.5 A4:.5 G4:2
            C5:1 B4:1 A4:1 G4:1 | C5:1 A4:1 G4:1 F4:1 | E4:2 D4:2 | C4:4
            """,
        chords: """
            C:2 F:2 C:4 C:2 F:2 C:4 | C:4 F:2 G:1 C:1 G:2 D:2 G:4 | G:4 Dm:4 C:4 C:4
            C:1 G:1 F:1 C:1 F:2 C:1 F:1 C:2 G:2 C:4
            """)

    static let ihrKinderlein = Carol(
        id: .ihrKinderlein, title: "Ihr Kinderlein, kommet", origin: "Johann Abraham Peter Schulz, 1794",
        beatsPerMinute: 168,
        melody: """
            R:3 A4:1 | A4:2 F#4:1 A4:1 | A4:2 F#4:1 A4:1 | G4:2 E4:1 G4:1 | F#4:2 R:1 A4:1 | A4:2 F#4:1 A4:1
            A4:2 F#4:1 A4:1 | G4:2 E4:1 G4:1 | F#4:2 R:1 F#4:1 | E4:2 E4:1 E4:1 | G4:2 G4:1 G4:1 | F#4:2 F#4:1 F#4:1
            B4:2 R:1 B4:1 | A4:2 A4:1 A4:1 | D5:2 A4:1 F#4:1 | G4:2 E4:1 C#4:1 | D4:4
            """,
        chords: """
            N:4 D:4 D:4 Em:2 A:2 D:4 | D:4 D:4 Em:2 A:2 D:4 | A:4 Em:4 D:4 G:4 | D:4 D:4 Em:2 A:2 D:4
            """)

    static let alleJahreWieder = Carol(
        id: .alleJahreWieder, title: "Alle Jahre wieder", origin: "Friedrich Silcher, 1842", beatsPerMinute: 104,
        melody: """
            A4:1.5 B4:.5 A4:1 G4:1 | F#4:2 E4:2 | D4:1 E4:.5 F#4:.5 G4:1 F#4:1 | E4:3 R:1 | F#4:1 A4:1 B4:1 A4:1
            D5:2 C#5:1 B4:1 | A4:1 G4:.5 F#4:.5 G4:1 A4:1 | F#4:3 R:1
            """,
        chords: """
            D:4 D:2 A:2 D:2 G:1 D:1 A:4 | D:2 G:1 D:1 G:2 A:1 G:1 D:2 Em:1 A:1 D:4
            """)

    static let leiseRieselt = Carol(
        id: .leiseRieselt, title: "Leise rieselt der Schnee", origin: "German traditional, words by Eduard Ebel, 1895",
        beatsPerMinute: 156,
        melody: """
            B4:2 B4:1 A4:1 B4:1 A4:1 | G4:5 R:1 | G4:2 E4:1 G4:1 F#4:1 E4:1 | D4:5 R:1
            A4:1 G#4:1 A4:1 C5:1 B4:1 A4:1 | G4:5 R:1 | A4:1.5 E4:.5 E4:1 F#4:1 E4:1 F#4:1 | G4:5 R:1
            """,
        chords: """
            G:3 D:3 G:3 G:3 | C:3 C:3 G:3 G:3 | D:3 D:3 G:3 G:3 | Am:3 D:3 G:3 G:3
            """)

    static let morgenKinder = Carol(
        id: .morgenKinder, title: "Morgen, Kinder, wird's was geben", origin: "Carl Gottlieb Hering, 1809",
        beatsPerMinute: 176,
        melody: """
            G4:1 D4:1 E4:1 D4:1 | E4:.5 G4:.5 F#4:.5 A4:.5 G4:1 D4:1 | B4:1 B4:.5 C5:.5 D5:1 B4:1 | C5:1 B4:1 A4:2
            G4:1 D4:1 E4:1 D4:1 | E4:.5 G4:.5 F#4:.5 A4:.5 G4:1 D4:1 | B4:1 B4:.5 C5:.5 D5:1 B4:1 | C5:1 B4:1 A4:2
            C5:1 C5:1 E5:1 E5:1 | A4:1 A4:1 D5:2 | G4:1 G4:1 C5:1 C5:1 | B4:.5 A4:.5 G4:.5 F#4:.5 G4:2
            """,
        chords: """
            G:4 C:1 D:1 G:2 G:4 C:1 G:1 D:2 | G:4 C:1 D:1 G:2 G:4 C:1 G:1 D:2 | C:4 D:4 G:2 C:2 G:1 D:1 G:2
            """)

    static let klingGloeckchen = Carol(
        id: .klingGloeckchen, title: "Kling, Glöckchen, klingelingeling", origin: "German tune, printed in 1862",
        beatsPerMinute: 144,
        melody: """
            C5:2 A4:1 Bb4:1 | C5:.5 D5:.5 C5:.5 D5:.5 C5:2 | Bb4:2 G4:1 C5:1 | A4:4 | G4:1 G4:1 A4:1 F4:1 | A4:2 G4:2
            Bb4:1 Bb4:1 C5:1 G4:1 | Bb4:2 A4:2 | G4:1 G4:1 A4:1 B4:1 | C5:2 G4:2 | A4:1 D5:1 C5:1 B4:1 | D5:2 C5:2
            C5:2 A4:1 Bb4:1 | C5:.5 D5:.5 C5:.5 D5:.5 C5:2 | Bb4:2 G4:1 C5:1 | A4:4
            """,
        chords: """
            F:4 F:4 Gm:2 C:2 F:4 | C:2 F:2 F:2 C:2 Gm:2 C:2 Gm:2 F:2 | C:2 F:1 G:1 C:4 F:1 G:1 C:1 G:1 G:2 C:2
            F:4 F:4 Gm:2 C:2 F:4
            """)

    static let esIstEinRos = Carol(
        id: .esIstEinRos, title: "Es ist ein Ros entsprungen", origin: "Speyer hymnal, 1599", beatsPerMinute: 108,
        melody: """
            R:2 C5:2 | C5:1 C5:1 D5:1 C5:1 | C5:2 A4:2 | Bb4:2 A4:1 G4:2 | F4:2 E4:1 | F4:2 C5:2 | C5:1 C5:1 D5:1 C5:1
            C5:2 A4:2 | Bb4:2 A4:1 G4:2 | F4:2 E4:1 | F4:2 R:1 A4:1 | G4:1 E4:1 F4:1 D4:1 | C4:2 R:1 C5:1
            C5:1 C5:1 D5:1 C5:1 | C5:2 A4:2 | Bb4:2 A4:1 G4:2 | F4:2 E4:1 | F4:4
            """,
        chords: """
            N:2 F:2 F:2 Bb:1 F:1 C:2 Dm:2 Bb:2 F:1 C:1 C:1 Dm:2 C:1
            F:4 F:2 Bb:1 F:1 C:2 Dm:2 Bb:2 F:1 C:1 C:1 Dm:2 C:1 | F:2 F:2 C:1 Am:1 Dm:1 G:1 C:4
            C:1 F:1 Bb:1 F:1 C:2 D:2 Gm:2 F:1 Gm:1 C:1 F:2 C:1 F:4
            """)

    static let suesserDieGlocken = Carol(
        id: .suesserDieGlocken, title: "Süßer die Glocken nie klingen", origin: "Thuringian folk song, 1841",
        beatsPerMinute: 160,
        melody: """
            A4:1.5 A4:.5 A4:1 A4:1 G4:1 A4:1 | C5:2 Bb4:1 G4:3 | G4:1.5 G4:.5 G4:1 G4:1 F4:1 G4:1 | A4:5 R:1
            C5:1.5 C5:.5 C5:1 C5:1 A4:1 F4:1 | F5:2 D5:1 D5:3 | C5:1.5 D5:.5 C5:1 C5:1 Bb4:1 G4:1 | F4:5 R:1
            G4:1.5 G4:.5 Bb4:1 A4:1 A4:1 C5:1 | C5:1.5 Bb4:.5 A4:1 G4:3 | G4:1.5 G4:.5 Bb4:1 A4:1 A4:1 C5:1
            C5:1.5 Bb4:.5 A4:1 G4:3 | C5:1.5 Bb4:.5 A4:1 A4:1 G4:1 F4:1 | F5:3 D5:3
            C5:1.5 D5:.5 C5:1 C5:1 Bb4:1 G4:1 | F4:5 R:1
            """,
        chords: """
            F:3 F:3 C:3 C:3 C:3 C:3 F:3 F:3 | F:3 F:3 Bb:3 Bb:3 F:3 C:3 F:3 F:3 | C:3 F:3 F:3 C:3 C:3 F:3 F:3 C:3
            F:3 F:3 Bb:3 Bb:3 F:3 C:3 F:3 F:3
            """)

    static let lasstUnsFroh = Carol(
        id: .lasstUnsFroh, title: "Lasst uns froh und munter sein", origin: "German traditional, 19th century",
        beatsPerMinute: 132,
        melody: """
            G4:1 G4:1 G4:.5 A4:.5 G4:.5 F4:.5 | E4:1 E4:1 E4:1 R:1 | F4:1 F4:1 F4:.5 G4:.5 F4:.5 E4:.5
            D4:1 D4:1 D4:1 R:1 | C4:1 D4:1 E4:1 F4:1 | G4:.5 A4:.5 G4:.5 A4:.5 G4:1 R:1
            C5:1 G4:1 G4:.5 A4:.5 G4:.5 F4:.5 | E4:1 D4:1 G4:1 R:1 | C5:1 G4:1 G4:.5 A4:.5 G4:.5 F4:.5
            E4:1 D4:1 C4:1 R:1
            """,
        chords: """
            C:4 C:4 Dm:4 G:4 | C:1 G:1 C:1 F:1 C:4 | C:4 C:1 G:3 | C:4 C:1 G:1 C:2
            """)

    static let tochterZion = Carol(
        id: .tochterZion, title: "Tochter Zion, freue dich", origin: "George Frideric Handel, 1747",
        beatsPerMinute: 126,
        melody: """
            D5:2 B4:1.5 C5:.5 | D5:2 G4:2 | A4:.5 B4:.5 C5:.5 D5:.5 C5:1 B4:1 | A4:4
            D5:.5 C5:.5 D5:.5 E5:.5 D5:1 D5:1 | G5:2 D5:2 | C5:1 B4:1 A4:1 A4:1 | G4:4
            B4:.5 A4:.5 B4:.5 C5:.5 B4:1 B4:1 | A4:2 G4:2 | C5:1 B4:1 A4:1 G4:1 | F#4:4
            G4:.5 F#4:.5 G4:.5 A4:.5 G4:1 G4:1 | E5:2 C#5:2 | D5:1 E5:.5 D5:.5 C#5:1.5 D5:.5 | D5:4
            D5:2 B4:1.5 C5:.5 | D5:2 G4:2 | A4:.5 B4:.5 C5:.5 D5:.5 C5:1 B4:1 | A4:4
            D5:.5 C5:.5 D5:.5 E5:.5 D5:1 D5:1 | G5:2 D5:2 | C5:1 B4:1 A4:1 A4:1 | G4:4
            """,
        chords: """
            G:4 G:4 D:3 G:1 D:4 | G:4 G:4 Am:1 G:1 D:2 G:4 | G:4 D:2 Em:2 Am:1 G:1 Am:1 Em:1 B:4
            Em:4 Em:2 A:2 Bm:1 Em:1 A:2 D:4 | G:4 G:4 D:3 G:1 D:4 | G:4 G:4 Am:1 G:1 D:2 G:4
            """)

    static let machtHochDieTuer = Carol(
        id: .machtHochDieTuer, title: "Macht hoch die Tür", origin: "Halle hymnal, 1704", beatsPerMinute: 126,
        melody: """
            B4:1 | D5:2 C5:1 | B4:2 A4:1 | G4:1 A4:1 B4:1 | A4:2 D5:1 | C5:2 C5:1 | B4:2 B4:1 | A4:1 G4:1 A4:1
            G4:2 B4:1 | A4:2 A4:1 | B4:1 C#5:1 D5:1 | D5:1 E5:1 C#5:1 | D5:2 A4:1 | B4:2 A4:1 | B4:1 C#5:1 D5:1
            D5:1 E5:1 C#5:1 | D5:2 D5:1 | E5:2 D5:1 | E5:2 D5:1 | E5:1 D5:1 C5:1 | B4:2 D5:1 | E5:2 D5:1 | E5:2 D5:1
            E5:1 D5:1 C5:1 | B4:2 D5:1 | G4:2 G4:1 | C5:2 B4:1 | A4:5 D5:1 | C5:2 B4:1 | A4:1 G4:1 A4:1 | G4:5
            """,
        chords: """
            N:1 G:3 G:2 D:1 G:3 D:3 | Am:3 G:3 D:3 G:3 | D:3 Bm:3 D:1 A:2 D:3 | G:2 D:1 Bm:3 D:1 A:2 D:3
            C:2 G:1 C:2 G:1 Am:3 G:3 | C:2 G:1 C:2 G:1 Am:3 G:3 | Em:3 C:2 G:1 D:6 | Am:2 G:1 D:3 G:5
            """)

    static let kommetIhrHirten = Carol(
        id: .kommetIhrHirten, title: "Kommet, ihr Hirten", origin: "Bohemian carol, printed in 1847",
        beatsPerMinute: 102,
        melody: """
            C5:1 C5:.5 A4:.5 D5:.5 Bb4:.5 | C5:1 C5:.5 A4:.5 D5:.5 Bb4:.5 | C5:1 A4:.5 C5:.5 G4:.5 A4:.5 | F4:3
            C5:1 C5:.5 A4:.5 D5:.5 Bb4:.5 | C5:1 C5:.5 A4:.5 D5:.5 Bb4:.5 | C5:1 A4:.5 C5:.5 G4:.5 A4:.5 | F4:3
            F4:1 A4:.5 F4:.5 A4:.5 C5:.5 | F4:1 A4:.5 F4:.5 G4:.5 C4:.5 | F4:1 A4:.5 F4:.5 A4:.5 C5:.5
            F4:1 A4:.5 F4:.5 G4:.5 C4:.5 | C5:1 A4:.5 C5:.5 G4:.5 A4:.5 | F4:2 R:1
            """,
        chords: """
            F:2 Bb:1 F:2 Bb:1 F:2 C:1 F:3 | F:2 Bb:1 F:2 Bb:1 F:2 C:1 F:3 | F:3 F:2 C:1 F:3 F:2 C:1 | F:2 C:1 F:3
            """)

    static let morgenKommtDerWeihnachtsmann = Carol(
        id: .morgenKommtDerWeihnachtsmann, title: "Morgen kommt der Weihnachtsmann",
        origin: "French tune, 18th century", beatsPerMinute: 132,
        melody: """
            D4:1 D4:1 A4:1 A4:1 | B4:1 B4:1 A4:2 | G4:1 G4:1 F#4:1 F#4:1 | E4:2 D4:2 | A4:1 A4:1 G4:1 G4:1
            F#4:1 F#4:1 E4:2 | A4:1 A4:1 G4:1 G4:1 | F#4:1 F#4:1 E4:2 | D4:1 D4:1 A4:1 A4:1 | B4:1 B4:1 A4:2
            G4:1 G4:1 F#4:1 F#4:1 | E4:2 D4:2
            """,
        chords: """
            D:4 G:2 D:2 G:2 D:2 A:2 D:2 | D:2 G:2 D:2 A:2 D:2 G:2 D:2 A:2 | D:4 G:2 D:2 G:2 D:2 A:2 D:2
            """)

    static let froehlicheWeihnacht = Carol(
        id: .froehlicheWeihnacht, title: "Fröhliche Weihnacht überall", origin: "Rebecca S. Cook, 1870",
        beatsPerMinute: 144,
        melody: """
            C5:.5 Bb4:.5 A4:.5 Bb4:.5 C5:1 A4:1 | F4:1 G4:1 A4:2 | A4:.5 G4:.5 F4:.5 G4:.5 A4:1 F4:1 | C4:1 E4:1 F4:2
            G4:1 C5:1 C5:2 | A4:1 C5:1 C5:2 | G4:1 D5:1 C5:1 A4:1 | C5:1 Bb4:.5 A4:.5 G4:2
            C5:.5 Bb4:.5 A4:.5 Bb4:.5 C5:1 A4:1 | F4:1 G4:1 A4:2 | A4:.5 G4:.5 F4:.5 G4:.5 A4:1 F4:1 | C4:1 E4:1 F4:2
            G4:1.5 A4:.5 Bb4:1 G4:1 | A4:1 Bb4:1 C5:2 | D5:1 C5:1 Bb4:1 A4:1 | Bb4:4 | G4:1.5 A4:.5 Bb4:1 G4:1
            A4:1 Bb4:1 C5:2 | C4:1 A4:1 A4:1 G4:1 | F4:3 R:1
            """,
        chords: """
            F:4 F:1 C:1 F:2 F:2 Dm:2 C:2 F:2 | C:4 F:4 G:2 F:2 C:4 | F:4 F:1 C:1 F:2 F:2 Dm:2 C:2 F:2
            C:4 F:4 Bb:2 D:2 Gm:4 | C:4 F:4 F:3 C:1 F:4
            """)

    static let amWeihnachtsbaum = Carol(
        id: .amWeihnachtsbaum, title: "Am Weihnachtsbaum die Lichter brennen", origin: "German folk tune, around 1830",
        beatsPerMinute: 80,
        melody: """
            D4:.5 D4:.5 F#4:.5 | A4:1 F#4:.5 A4:.5 D5:.5 B4:.5 | A4:1 F#4:.5 A4:.5 B4:.5 A4:.5 | G4:1 E4:1 A4:.5 A4:.5
            F#4:1 R:.5 F#4:.5 F#4:.5 A4:.5 | G4:1 E4:.5 G4:.5 G4:.5 B4:.5 | A4:1 F#4:.5 F#4:.5 F#4:.5 A4:.5
            G4:1 E4:1 A4:.5 A4:.5 | F#4:1 R:.5
            """,
        chords: """
            N:1.5 D:3 D:3 Em:2 A:1 D:3 | Em:3 D:3 Em:2 A:1 D:1.5
            """)

    static let derChristbaum = Carol(
        id: .derChristbaum, title: "Der Christbaum ist der schönste Baum", origin: "Georg Eisenbach, 1842",
        beatsPerMinute: 116,
        melody: """
            D4:1 | B4:1 G4:1 C5:1 A4:1 | D5:1.5 C5:.5 B4:1 A4:1 | G4:1 D4:1 C5:1 B4:1 | B4:1 A4:1 R:1 D5:1
            D5:1 B4:1 E5:1.5 D5:.5 | D5:.5 C5:.5 C5:.5 B4:.5 C5:1 C5:1 | C5:1 A4:1 D5:1.5 C5:.5
            C5:.5 B4:.5 B4:.5 A4:.5 B4:1 D4:1 | E4:1 F#4:1 G4:1 A4:1 | B4:2 G4:1 F#4:1 | G4:1 A4:1 B4:1 C5:1
            D5:2 B4:1 E5:1 | D5:2 C5:2 | B4:2 R:1
            """,
        chords: """
            N:1 G:2 Am:2 G:3 D:1 G:2 D:1 G:1 D:3 G:1 | G:2 C:2 Am:4 D:4 G:4 | C:2 Em:1 D:1 G:3 D:1 G:1 D:1 G:1 C:1
            G:3 C:1 G:2 D:2 G:3
            """)

    static let vomHimmelHoch = Carol(
        id: .vomHimmelHoch, title: "Vom Himmel hoch, da komm ich her", origin: "Martin Luther, 1539",
        beatsPerMinute: 104,
        melody: """
            D5:1 | C#5:1 B4:1 C#5:1 A4:1 | B4:1 C#5:1 D5:1 D5:1 | D5:1 A4:1 A4:1 F#4:1 | A4:1 G4:1 F#4:1 F#4:1
            B4:1 B4:1 A4:1 C#5:1 | D5:1 B4:1 A4:1 D5:1 | C#5:1 B4:1 A4:1 B4:1 | G4:1 E4:1 D4:1
            """,
        chords: """
            D:1 A:1 E:1 A:1 D:1 G:1 A:1 D:2 | D:4 D:1 Em:1 F#:1 Bm:1 | G:2 D:1 A:1 Bm:1 E:1 A:1 Bm:1
            A:1 G:1 D:1 G:1 Em:1 A:1 D:1
            """)

    static let vomHimmelHochOEngel = Carol(
        id: .vomHimmelHochOEngel, title: "Vom Himmel hoch, o Engel, kommt", origin: "Paderborn hymnal, 1616",
        beatsPerMinute: 160,
        melody: """
            A4:1 | A4:1 G4:1 F4:1 C5:2 A4:1 | F4:1 G4:1 A4:1 F4:3 | C5:3 A4:3 | C5:3 A4:3
            F4:1 G4:1 A4:1 C5:1 Bb4:1 A4:1 | F4:2 E4:1 F4:2 C5:1 | C5:2 Bb4:1 A4:2 D5:1 | C5:1 Bb4:1 A4:1 G4:2 C5:1
            G4:1 A4:1 Bb4:1 C5:2 F4:1 | F4:2 E4:1 F4:2 Bb4:1 | Bb4:1 A4:1 G4:1 A4:1 Bb4:1 C5:1 | A4:2 G4:1 F4:2
            """,
        chords: """
            N:1 F:6 F:6 | F:3 Dm:3 F:3 Dm:3 | F:3 C:1 Gm:1 F:1 Dm:2 C:1 F:3 | F:2 Gm:1 F:2 Bb:1 F:3 C:3
            C:3 F:3 F:2 C:1 F:2 Bb:1 | Gm:3 F:3 F:2 C:1 F:2
            """)

    static let mariaDurchEinDornwald = Carol(
        id: .mariaDurchEinDornwald, title: "Maria durch ein Dornwald ging",
        origin: "Eichsfeld folk song, printed in 1850", beatsPerMinute: 84,
        melody: """
            D4:1 | G4:1.5 A4:.5 Bb4:1 D5:1 | Bb4:1 A4:.5 G4:.5 A4:2 | Bb4:1 Bb4:.5 Bb4:.5 C5:2 | D5:2 R:1 Bb4:.5 C5:.5
            D5:1.5 C5:.5 D5:1 Eb5:.5 D5:.5 | C5:1.5 Bb4:.5 C5:1 D5:.5 C5:.5 | Bb4:1.5 A4:.5 Bb4:.5 Bb4:.5 C5:.5 Bb4:.5
            A4:1.5 G4:.5 A4:1 A4:1 | G4:1.5 A4:.5 Bb4:1 D5:1 | Bb4:.5 A4:.5 G4:2
            """,
        chords: """
            N:1 Gm:4 Gm:2 D:2 Gm:2 F:2 Bb:4 | Bb:4 F:4 Gm:4 D:4 | Gm:2 Bb:2 D:1 Gm:2
            """)

    static let esKommtEinSchiff = Carol(
        id: .esKommtEinSchiff, title: "Es kommt ein Schiff, geladen", origin: "Andernach hymnal, 1608",
        beatsPerMinute: 126,
        melody: """
            A4:1 | A4:2 A4:1 C5:2 C5:1 | D5:3 D5:2 A4:1 | Bb4:2 Bb4:1 G4:2 G4:1 | A4:2 R:1 F4:1 | A4:1 C5:1 D5:1 D5:1
            C5:.5 Bb4:.5 A4:.5 G4:.5 F4:1 G4:1 | A4:1 G4:1 F4:1 E4:1 | D4:3
            """,
        chords: """
            N:1 Dm:3 Am:3 Dm:6 Bb:3 C:3 | F:4 F:2 Bb:2 F:3 C:1 F:1 C:1 Dm:1 A:1 Dm:3
            """)

    static let oHeilandReiss = Carol(
        id: .oHeilandReiss, title: "O Heiland, reiß die Himmel auf", origin: "Rheinfels hymnal, 1666",
        beatsPerMinute: 138,
        melody: """
            D4:1 | F4:2 G4:1 A4:2 D4:1 | F4:1 E4:2 D4:3 | A4:1 A4:1 B4:1 C5:2 F4:1 | A4:1 G4:2 F4:3
            C5:1 C5:1 C5:1 C5:2 A4:1 | D5:2 D5:1 C5:3 | A4:1 A4:1 G4:1 A4:2 F4:1 | G4:1 E4:2 D4:2
            """,
        chords: """
            N:1 Dm:2 C:1 Dm:3 Dm:1 A:2 Dm:3 | F:2 G:1 C:2 F:1 F:1 C:2 F:3 | F:3 C:2 F:1 Dm:3 C:3
            Dm:2 C:1 A:2 Dm:1 Gm:1 A:2 Dm:2
            """)

    static let josephLieber = Carol(
        id: .josephLieber, title: "Joseph, lieber Joseph mein", origin: "Resonet in laudibus, 14th century",
        beatsPerMinute: 192,
        melody: """
            A4:2 F#4:1 D4:2 F#4:1 | A4:2 B4:1 A4:3 | A4:2 F#4:1 D4:1 D4:1 F#4:1 | A4:2 B4:1 A4:3 | G4:2 G4:1 G4:2 A4:1
            G4:2 F#4:1 E4:2 F#4:1 | A4:2 F#4:1 D4:2 F#4:1 | E4:2 D4:1 E4:2 F#4:1 | D4:3 D4:2 A4:1
            A4:2 A4:1 A4:1 A4:1 A4:1 | D5:1 D5:1 C#5:1 B4:2 A4:1 | D5:1 D5:1 C#5:1 B4:2 A4:1 | A4:2 G#4:1 A4:3
            D4:2 E4:1 F#4:1 F#4:1 G4:1 | A4:2 G4:1 F#4:2 G4:1 | E4:2 E4:1 D4:2 R:1 | A4:3 F#4:3 | A4:3 F#4:3
            D4:2 E4:1 F#4:2 A4:1 | G4:2 F#4:1 E4:2 F#4:1 | D4:6
            """,
        chords: """
            D:6 D:2 G:1 D:3 D:6 D:2 G:1 D:3 | G:6 Em:2 D:1 A:3 D:6 Em:2 D:1 A:3 D:6
            D:6 D:2 A:1 G:2 D:1 D:2 A:1 G:2 D:1 A:2 E:1 A:3 | D:2 A:1 D:3 D:2 G:1 D:3 A:3 D:3
            D:6 D:6 G:2 A:1 D:3 Em:3 A:3 D:6
            """)

    static let zuBethlehemGeboren = Carol(
        id: .zuBethlehemGeboren, title: "Zu Bethlehem geboren", origin: "French chanson, 1599", beatsPerMinute: 104,
        melody: """
            C4:1 | F4:1.5 G4:.5 A4:1 G4:1 | F4:2 E4:1 F4:1 | G4:1 F4:.5 G4:.5 A4:1 G4:1 | F4:2 R:1 C5:1
            C5:1 A4:1 Bb4:1 C5:1 | D5:2 Bb4:1 Bb4:1 | A4:1 Bb4:1 C5:1 Bb4:.5 A4:.5 | G4:3 R:1 | C5:2 G4:2
            A4:2 G4:1 A4:.5 Bb4:.5 | C5:1 F4:.5 G4:.5 A4:1 G4:1 | F4:3
            """,
        chords: """
            N:1 F:3 C:1 F:2 C:1 F:1 C:2 F:1 C:1 F:4 | F:4 Bb:4 F:4 C:4 | F:2 C:2 F:2 C:2 F:3 C:1 F:3
            """)

    static let stillStillStill = Carol(
        id: .stillStillStill, title: "Still, still, still", origin: "Salzburg folk song, printed in 1865",
        beatsPerMinute: 92,
        melody: """
            C5:1 F5:1 | A4:1 C5:1 | F4:1 F4:.5 A4:.5 | G4:1 G4:.5 Bb4:.5 | E4:1 E4:.5 G4:.5 | F4:2 | R:1 F4:1
            G4:1 G4:.5 A4:.5 | Bb4:1 G4:1 | A4:1 A4:.5 Bb4:.5 | C5:1 A4:1 | G4:1 G4:.5 A4:.5 | Bb4:1 G4:1
            A4:1 A4:.5 Bb4:.5 | C5:1 A4:1 | C5:1 F5:1 | A4:1 C5:1 | F4:1 F4:.5 A4:.5 | G4:1 G4:.5 Bb4:.5
            E4:1 E4:.5 G4:.5 | F4:2
            """,
        chords: """
            F:4 F:2 Gm:2 C:2 F:2 F:2 | C:4 F:4 C:4 F:4 | F:4 F:2 Gm:2 C:2 F:2
            """)

    static let wasSollDasBedeuten = Carol(
        id: .wasSollDasBedeuten, title: "Was soll das bedeuten", origin: "Silesian folk song, printed in 1842",
        beatsPerMinute: 126,
        melody: """
            G4:.5 A4:.5 | B4:1 B4:1 A4:.5 B4:.5 | C5:1 C5:1 B4:.5 C5:.5 | D5:1 D5:1 C5:.5 B4:.5 | A4:2 G4:.5 A4:.5
            B4:1 B4:1 A4:.5 B4:.5 | C5:1 C5:1 B4:.5 C5:.5 | D5:1 D5:1 C5:.5 B4:.5 | A4:2 R:1
            A4:1 A4:.5 G4:.5 A4:.5 C5:.5 | B4:2 R:1 | B4:1 B4:.5 A4:.5 B4:.5 C5:.5 | A4:2 D5:.5 C5:.5
            B4:1 D5:1 C5:.5 B4:.5 | A4:.5 B4:.5 C5:1 B4:.5 A4:.5 | G4:.5 A4:.5 B4:1 A4:1 | G4:2
            """,
        chords: """
            N:1 G:3 C:2 G:1 G:3 D:3 | G:3 C:2 G:1 G:3 D:3 | D:3 G:3 G:3 D:3 | G:3 Am:2 D:1 G:2 D:1 G:2
            """)

    static let aufDemBerge = Carol(
        id: .aufDemBerge, title: "Auf dem Berge, da wehet der Wind", origin: "Silesian folk song, printed in 1841",
        beatsPerMinute: 176,
        melody: """
            D5:.5 C5:.5 | B4:1.5 C5:.5 B4:1 A4:1 B4:1 A4:1 | G4:4 R:1 G4:1 | A4:1.5 B4:.5 A4:1 F#4:1 E4:1 F#4:1
            G4:4 R:1 B4:1 | A4:1 B4:1 C#5:1 D5:1 F#4:1 B4:1 | A4:1 E4:1 G4:1 F#4:2 B4:1
            A4:1 B4:1 C#5:1 D5:1 A4:1 F#4:1 | G4:1 E4:1 A4:1 D4:2 C5:1 | B4:1 A4:1 A4:1 A4:1 G4:1 G4:1
            F#4:1 E4:1 F#4:1 G4:2 C5:1 | B4:1 A4:1 A4:1 A4:1 G4:1 G4:1 | F#4:1 E4:1 F#4:1 G4:2 D4:1
            G4:1 G4:1 G4:1 Bb4:1 A4:1 G4:1 | F#4:2 A4:1 D4:1 D4:1 D4:1 | G4:1 G4:1 G4:1 Bb4:1 A4:1 G4:1
            F#4:2 A4:1 D4:1 D4:2 | B4:3 G4:3 | B4:3 G4:2
            """,
        chords: """
            N:1 G:3 D:3 G:6 D:6 G:6 | A:3 Bm:3 A:3 D:3 A:3 D:3 Em:2 A:1 D:3 | D:3 G:3 D:3 G:2 D:1 D:3 G:3 D:3 G:3
            G:3 Gm:3 D:6 G:3 Gm:3 D:6 G:6 G:5
            """)

    static let derHeilandIstGeboren = Carol(
        id: .derHeilandIstGeboren, title: "Der Heiland ist geboren", origin: "Bavarian manuscript, around 1780",
        beatsPerMinute: 176,
        melody: """
            F4:1 | F4:1 C4:1 A4:1 F4:1 C4:1 A4:1 | F4:1 F5:1 E5:.5 D5:.5 C5:2 C5:1 | Bb4:1 G4:1 Bb4:1 A4:1 F4:1 A4:1
            G4:5 F4:1 | F4:1 C4:1 A4:1 F4:1 C4:1 A4:1 | F4:1 F5:1 E5:.5 D5:.5 C5:2 C5:1
            Bb4:1 G4:1 Bb4:1 A4:1 F4:1 A4:1 | G4:5 C5:1 | C5:1 G4:1 C5:1 C5:1 A4:1 C5:1 | C5:1 Bb4:1 A4:1 G4:2 C5:1
            C5:1 G4:1 C5:1 C5:1 A4:1 C5:1 | C5:1 Bb4:1 A4:1 G4:2 F4:1 | F4:1 C4:1 A4:1 F4:1 C4:1 A4:1
            F4:1 F5:1 E5:.5 D5:.5 C5:2 C5:1 | Bb4:1 G4:1 C5:1 A4:1 F4:1 C5:.5 D5:.5 | C5:1 Bb4:1 G4:1 F4:2
            """,
        chords: """
            N:1 F:6 F:3 C:3 C:3 F:3 C:5 F:1 | F:6 F:3 C:3 C:3 F:3 C:6 | C:3 F:3 F:3 C:3 C:3 F:3 F:3 C:2 F:1
            F:6 F:3 C:3 C:3 F:3 C:3 F:2
            """)

    static let freuDichErd = Carol(
        id: .freuDichErd, title: "Freu dich, Erd und Sternenzelt", origin: "Bohemian carol, around 1500",
        beatsPerMinute: 168,
        melody: """
            G4:1 A4:1 B4:1 C5:1 | D5:1 D5:1 D5:2 | C5:1 D5:1 E5:2 | D5:3 R:1 | D5:1 D5:1 C5:1 C5:1 | B4:1 B4:1 A4:2
            B4:1 C5:1 A4:2 | G4:3 R:1 | B4:1 A4:1 B4:1 C5:1 | D5:2 A4:2 | B4:1 A4:1 B4:1 C5:1 | D5:2 A4:2 | G4:2 E5:2
            D5:1 B4:1 A4:2 | G4:4
            """,
        chords: """
            G:4 G:4 C:4 G:4 | G:2 Am:2 G:2 D:2 G:1 C:1 D:2 G:4 | G:4 D:4 G:4 D:4 | C:4 G:2 D:2 G:4
            """)

    static let lobtGott = Carol(
        id: .lobtGott, title: "Lobt Gott, ihr Christen alle gleich", origin: "Nikolaus Herman, 1554",
        beatsPerMinute: 116,
        melody: """
            G4:1 | D5:1 D5:1 D5:1 D5:1 | E5:1 D5:.5 C5:.5 B4:1 A4:1 | B4:.5 C#5:.5 D5:1 E5:1 E5:1 | D5:3 D5:1
            D5:1 D5:1 D5:1 B4:.5 C5:.5 | D5:1 C5:.5 B4:.5 A4:1 D5:1 | C5:1 B4:1 A4:1 A4:1
            G4:.5 A4:.5 B4:.5 C5:.5 D5:1 D5:1 | C5:1 B4:.5 A4:.5 B4:1 A4:1 | G4:3
            """,
        chords: """
            G:1 D:2 G:2 C:2 G:1 D:1 G:1 D:1 Em:1 A:1 D:4 | G:4 G:2 D:2 Am:1 G:1 D:2 | G:4 Am:2 G:1 D:1 G:3
            """)

    static let inDulciJubilo = Carol(
        id: .inDulciJubilo, title: "In dulci jubilo", origin: "German carol, 14th century", beatsPerMinute: 152,
        melody: """
            F4:1 | F4:2 F4:1 | A4:2 Bb4:1 | C5:2 D5:1 | C5:3 | F4:2 F4:1 | A4:2 Bb4:1 | C5:2 D5:1 | C5:3 | C5:2 D5:1
            C5:2 Bb4:1 | A4:1.5 Bb4:.5 A4:.5 G4:.5 | F4:2 F4:1 | G4:2 G4:1 | A4:2 G4:1 | F4:2 G4:1 | A4:3 | C5:2 D5:1
            C5:2 Bb4:1 | A4:1.5 Bb4:.5 A4:.5 G4:.5 | F4:2 F4:1 | G4:2 G4:1 | A4:2 G4:1 | F4:2 G4:1 | A4:3 | D4:2 D4:1
            E4:2 E4:1 | F4:.5 E4:.5 F4:.5 G4:.5 A4:.5 Bb4:.5 | C5:3 | A4:2 A4:1 | G4:2 G4:1 | F4:5
            """,
        chords: """
            N:1 F:3 F:3 F:2 Bb:1 F:3 | F:3 F:3 F:2 Bb:1 F:3 | F:2 Bb:1 F:2 C:1 F:2 C:1 Dm:3 | C:3 F:2 C:1 Dm:2 C:1 F:3
            F:2 Bb:1 F:2 C:1 F:2 C:1 Dm:3 | C:3 F:2 C:1 Dm:2 C:1 F:3 | Bb:3 C:3 F:3 C:3 | F:3 C:3 F:5
            """)

    static let ichStehAnDeinerKrippen = Carol(
        id: .ichStehAnDeinerKrippen, title: "Ich steh an deiner Krippen hier", origin: "Schemelli's songbook, 1736",
        beatsPerMinute: 92,
        melody: """
            G4:1 | C5:1 D5:1 Eb5:1 C5:1 | Bb4:1.5 Ab4:.5 G4:1 Bb4:1 | Eb4:1.5 D4:.5 Eb4:1 F4:1 | G4:2 G4:1 G4:1
            C5:1 D5:1 Eb5:1 C5:1 | Bb4:1.5 Ab4:.5 G4:1 Bb4:1 | Eb4:1.5 D4:.5 Eb4:1 F4:1 | G4:2 G4:1 Bb4:1
            Eb5:1 Bb4:1 C5:1 Bb4:1 | Ab4:1.5 Bb4:.5 G4:1 Bb4:1 | Eb5:1 Bb4:1 C5:1 Bb4:1 | Ab4:1.5 Bb4:.5 G4:1 G4:1
            A4:1 B4:1 C5:.5 Eb5:.5 D5:.5 C5:.5 | B4:2 C5:1
            """,
        chords: """
            Cm:1 Cm:1 G:1 Cm:2 Eb:4 Cm:3 Fm:1 G:3 Cm:1 | Cm:1 G:1 Cm:2 Eb:4 Cm:3 Fm:1 G:3 Eb:1
            Eb:2 Ab:1 Eb:1 Fm:2 Eb:2 Eb:2 Ab:1 Eb:1 Fm:2 Eb:1 Cm:1 | F:1 G:1 Cm:1 Fm:1 G:2 Cm:1
            """)

    static let alsIchBeiMeinenSchafen = Carol(
        id: .alsIchBeiMeinenSchafen, title: "Als ich bei meinen Schafen wacht", origin: "Cologne hymnal, 1623",
        beatsPerMinute: 192,
        melody: """
            Bb4:2 A4:1 G4:1 | F4:3 F4:1 | G4:2 A4:2 | Bb4:4 | Bb4:2 A4:1 G4:1 | F4:3 F4:1 | G4:2 A4:2 | Bb4:4
            R:2 Bb4:2 | A4:3 A4:1 | G4:4 | A4:3 A4:1 | G4:4 | Bb4:2 C5:2 | D5:4 | Bb4:2 C5:2 | D5:4 | D5:2 C5:1 Bb4:1
            A4:2 G4:2 | A4:2 F#4:2 | G4:4 | D5:2 C5:1 Bb4:1 | A4:2 G4:2 | A4:2 F#4:2 | G4:4
            """,
        chords: """
            Bb:2 F:2 Bb:4 Eb:2 F:2 Bb:4 | Bb:2 F:2 Bb:4 Eb:2 F:2 Bb:4 | N:2 Gm:2 D:4 Gm:4 D:4 Gm:4
            Bb:2 F:2 Bb:4 Bb:2 F:2 Bb:4 | Gm:2 Cm:2 D:2 Eb:2 D:4 Gm:4 | Gm:2 Cm:2 D:2 Eb:2 D:4 Gm:4
            """)

    static let esWirdScho = Carol(
        id: .esWirdScho, title: "Es wird scho glei dumpa", origin: "Anton Reidinger, 1884", beatsPerMinute: 88,
        melody: """
            D4:1 | G4:1 G4:1 A4:1 | B4:.75 D5:.25 D5:1.5 C5:.5 | B4:1 B4:1 A4:1 | G4:2 D4:1 | G4:1 G4:1 A4:1
            B4:.75 D5:.25 D5:1.5 C5:.5 | B4:1 B4:1 A4:1 | G4:2 B4:.5 C5:.5 | D5:1 B4:1 D5:1 | D5:.5 C5:.5 A4:1.5 C5:.5
            B4:1 G4:1 B4:1 | A4:2 D4:1 | G4:1 G4:1 A4:1 | B4:.75 D5:.25 D5:1.5 C5:.5 | B4:1 B4:1 A4:1 | G4:2 B4:.5 D4:.5
            G4:2 B4:.5 D4:.5 | G4:1.5 D4:.5 G4:.5 B4:.5 | D5:1 B4:.5 G4:.5 A4:.5 D4:.5 | G4:2
            """,
        chords: """
            N:1 G:2 D:1 G:3 G:2 D:1 G:3 | G:2 D:1 G:3 G:2 D:1 G:3 | G:3 D:3 G:3 D:3 | G:2 D:1 G:3 G:2 D:1 G:3
            G:3 G:3 G:2 D:1 G:2
            """)

    static let wachetAuf = Carol(
        id: .wachetAuf, title: "Wachet auf, ruft uns die Stimme", origin: "Philipp Nicolai, 1599", beatsPerMinute: 116,
        melody: """
            C4:2 E4:2 | G4:3 G4:1 | G4:1 G4:1 A4:1 G4:1 | A4:2 G4:2 | R:1 G4:1 C5:1 G4:1 | C5:1 E5:1 D5:1 E5:1
            D5:2 G4:2 | R:1 G4:1 C5:1 G4:1 | A4:1 E4:1 F4:1 D4:1 | C4:4 | C4:2 E4:2 | G4:3 G4:1 | G4:1 G4:1 A4:1 G4:1
            A4:2 G4:2 | R:1 G4:1 C5:1 G4:1 | C5:1 E5:1 D5:1 E5:1 | D5:2 G4:2 | R:1 G4:1 C5:1 G4:1 | A4:1 E4:1 F4:1 D4:1
            C4:4 | R:2 G4:2 | G4:3 F4:1 | E4:1 D4:1 C4:2 | R:2 G4:2 | G4:3 F4:1 | E4:1 D4:1 C4:2 | D4:1 E4:1 F4:2
            E4:2 G4:2 | A4:1 B4:1 C5:2 | C5:1 E5:1 D5:2 | C5:2 G4:2 | C5:1 G4:1 A4:1 E4:1 | F4:1 D4:1 | C4:4
            """,
        chords: """
            C:4 C:4 C:2 F:1 C:1 F:2 C:2 C:4 | C:2 G:1 C:1 G:4 C:4 F:1 C:1 Dm:1 G:1 C:4 | C:4 C:4 C:2 F:1 C:1 F:2 C:2 C:4
            C:2 G:1 C:1 G:4 C:4 F:1 C:1 Dm:1 G:1 C:4 | C:4 C:3 F:1 C:1 G:1 C:2 | C:4 C:3 F:1 C:1 G:1 C:2
            G:1 C:1 F:2 C:4 F:1 G:1 C:2 C:2 G:2 | C:4 C:2 F:1 C:1 Dm:1 G:1 C:4
            """)

    static let auldLangSyne = Carol(
        id: .auldLangSyne, title: "Auld Lang Syne", origin: "Scottish traditional, 1799", beatsPerMinute: 104,
        melody: """
            C4:1 | F4:1.5 F4:.5 F4:1 A4:1 | G4:1.5 F4:.5 G4:1 A4:1 | F4:1.5 F4:.5 A4:1 C5:1 | D5:3 D5:1
            C5:1.5 A4:.5 A4:1 F4:1 | G4:1.5 F4:.5 G4:1 A4:1 | F4:1.5 D4:.5 D4:1 C4:1 | F4:3 D5:1
            C5:1.5 A4:.5 A4:1 F4:1 | G4:1.5 F4:.5 G4:1 D5:1 | C5:1.5 A4:.5 A4:1 C5:1 | D5:3 D5:1
            C5:1.5 A4:.5 A4:1 F4:1 | G4:1.5 F4:.5 G4:1 A4:1 | F4:1.5 D4:.5 D4:1 C4:1 | F4:3
            """,
        chords: """
            N:1 | F:4 C:4 F:4 Bb:4 | F:4 C:4 Bb:2 C:2 F:4
            F:4 C:4 F:4 Bb:4 | F:4 C:4 Bb:2 C:2 F:3
            """)

    static let blueDanube = Carol(
        id: .blueDanube, title: "The Blue Danube", origin: "Johann Strauss II, 1867", beatsPerMinute: 172,
        melody: """
            Bb3:1 | Bb3:1 D4:1 F4:1 | F4:2 F5:1 | F5:2 D5:1 | D5:2 Bb3:1 | Bb3:1 D4:1 F4:1 | F4:2 F5:1 | F5:2 Eb5:1
            Eb5:2 A3:1
            A3:1 C4:1 G4:1 | G4:2 G5:1 | G5:2 Eb5:1 | Eb5:2 A3:1 | A3:1 C4:1 G4:1 | G4:2 G5:1 | G5:2 D5:1 | D5:2 Bb3:1
            Bb3:1 D4:1 F4:1 | Bb4:2 Bb5:1 | Bb5:2 F5:1 | F5:2 Bb3:1 | Bb3:1 D4:1 F4:1 | Bb4:2 Bb5:1 | Bb5:2 G5:1
            G5:2 C5:1
            C5:1 Eb5:1 G5:1 | G5:3 | G5:1 E5:1 F5:1 | D6:3 | D6:1 Bb5:1 D5:1 | D5:2 C5:1 | G5:2 F5:1 | Bb4:2
            """,
        chords: """
            N:1 | Bb:3 Bb:3 Bb:3 Bb:3 Bb:3 Bb:3 F:3 Cm:3
            F:3 Cm:3 Cm:3 Cm:3 F:3 Cm:3 F:3 Bb:3
            Bb:3 Bb:3 Bb:3 Bb:3 Bb:3 Bb:3 Eb:3 Eb:3
            Cm:3 Cm:3 Cm:3 Bb:3 Bb:3 Bb:3 F:3 Bb:2
            """)

    static let radetzkyMarch = Carol(
        id: .radetzkyMarch, title: "Radetzky March", origin: "Johann Strauss I, 1848", beatsPerMinute: 208,
        melody: """
            B4:.5 Bb4:.5 | B4:1 B4:.5 Bb4:.5 B4:1 B4:.5 Bb4:.5 | B4:1 A4:1 G4:1 B4:.5 Bb4:.5
            B4:1 B4:.5 Bb4:.5 B4:1 B4:.5 Bb4:.5 | B4:1 E5:1 D5:1 D5:.5 B4:.5
            C5:1 E5:1 D5:1 D5:.5 A4:.5 | B4:1 E5:1 D5:1 D5:.5 B4:.5 | A4:1 F#5:1 G4:1 E5:1
            A4:1 D5:.5 C#5:.5 D5:.5 E5:.5 D5:.5 C5:.5
            B4:1 B4:.5 Bb4:.5 B4:1 B4:.5 Bb4:.5 | B4:1 A4:1 G4:1 B4:.5 Bb4:.5
            B4:1 B4:.5 Bb4:.5 B4:1 B4:.5 Bb4:.5 | B4:1 E5:1 D5:1 D5:.5 B4:.5
            C#5:1 B5:1 A5:2 | A5:1 A5:1 G5:2 | F#5:1.5 E5:.5 D5:.5 C5:.5 B4:.5 A4:.5 | G4:1 G4:1 R:1
            """,
        chords: """
            N:1 | G:4 G:4 G:4 G:4 | D:4 G:4 D:2 A:2 D:4
            G:4 G:4 G:4 G:4 | A:2 D:2 D:2 G:2 D:4 G:3
            """)

    static let odeToJoy = Carol(
        id: .odeToJoy, title: "Ode to Joy", origin: "Ludwig van Beethoven, 1824", beatsPerMinute: 120,
        melody: """
            B4:1 B4:1 C5:1 D5:1 | D5:1 C5:1 B4:1 A4:1 | G4:1 G4:1 A4:1 B4:1 | B4:1.5 A4:.5 A4:2
            B4:1 B4:1 C5:1 D5:1 | D5:1 C5:1 B4:1 A4:1 | G4:1 G4:1 A4:1 B4:1 | A4:1.5 G4:.5 G4:2
            A4:1 A4:1 B4:1 G4:1 | A4:1 B4:.5 C5:.5 B4:1 G4:1 | A4:1 B4:.5 C5:.5 B4:1 A4:1
            G4:1 A4:1 D4:1 B4:2 B4:1 C5:1 D5:1
            D5:1 C5:1 B4:1 A4:1 | G4:1 G4:1 A4:1 B4:1 | A4:1.5 G4:.5 G4:2
            """,
        chords: """
            G:4 D:4 G:4 D:4 | G:4 D:4 G:4 D:2 G:2
            D:2 G:2 D:2 G:2 D:2 B:2 Em:1 A:1 D:1 G:5 | D:4 G:4 D:2 G:2
            """)

    static let champagneGalop = Carol(
        id: .champagneGalop, title: "Champagne Galop", origin: "Hans Christian Lumbye, 1845", beatsPerMinute: 132,
        melody: """
            D4:.5 F#4:.25 F#4:.25 F#4:.5 A4:.25 A4:.25 | A4:1 R:1 | R:1 A3:1
            R:.25 A4:.25 Ab4:.25 A4:.25 B4:.25 C#5:.25 D5:.25 E5:.25
            F#5:.5 F5:.5 F#5:1.5 A4:.5 Ab4:.5 A4:.5 | D5:.5 C#5:.5 D5:1.5 F#4:.5 F4:.5 F#4:.5
            B4:.5 Ab4:.5 A4:1.5 E4:.5 F#4:.5 G4:.5 | B4:.5 Ab4:.5 A4:1.5 F#4:.5 A4:.5 D5:.5
            F#5:.5 F5:.5 F#5:1.5 A4:.5 Ab4:.5 A4:.5 | D5:.5 C#5:.5 D5:1.5 F#4:.5 F4:.5 F#4:.5
            E5:.5 Eb5:.5 E5:1.5 B4:.5 C#5:.5 B4:.5 | A4:.5 Ab4:.5 A4:1 R:1 A5:1
            F#5:.5 R:.5 A4:.5 R:.5 F#5:.5 R:.5 A5:.25 B5:.25 A5:.5 | G5:.25 A5:.25 G5:.5 E5:.75 A4:.25 A4:2
            E5:.5 R:.5 A4:.5 R:.5 E5:.5 R:.5 G5:.25 A5:.25 G5:.5 | F#5:.25 G5:.25 F#5:.5 D5:.75 A4:.25 A4:2
            F#5:.5 F5:.5 F#5:1.5 A4:.5 Ab4:.5 A4:.5 | D5:.5 C#5:.5 D5:1.5 F#4:.5 F4:.5 F#4:.5
            B4:.5 Ab4:.5 A4:1.5 E4:.5 F#4:.5 G4:.5 | B4:.5 Ab4:.5 A4:.5 C#5:.5 D5:1 R:1
            """,
        chords: """
            D:2 D:2 N:1 A:1 A:2 | D:4 D:4 A:4 D:4 | D:4 D:4 E:4 A:4
            D:4 A:4 A:4 D:4 | D:4 D:4 A:4 A:2 D:2
            """)

    static let fledermausWaltz = Carol(
        id: .fledermausWaltz, title: "Fledermaus Waltz", origin: "Johann Strauss II, 1874", beatsPerMinute: 186,
        melody: """
            D5:.5 C#5:.5 D5:.5 E5:.5 D5:.5 C5:.5 | B4:.5 Bb4:.5 B4:.5 C5:.5 B4:.5 A4:.5 | G4:.5 B4:.5 D5:1 E5:1 | E5:3
            E5:.5 Eb5:.5 E5:.5 G5:.5 F#5:.5 E5:.5 | C5:.5 C5:.5 C5:1 C5:1 | E5:.5 Eb5:.5 E5:.5 G5:.5 F#5:.5 E5:.5
            B4:.5 B4:.5 B4:1 B4:1
            D5:.5 C#5:.5 D5:.5 E5:.5 D5:.5 C5:.5 | B4:.5 Bb4:.5 B4:.5 C5:.5 B4:.5 A4:.5 | G4:.5 B4:.5 D5:1 E5:1 | F#5:3
            F#5:.5 F5:.5 F#5:.5 B5:.5 Bb5:.5 Ab5:.5 | E5:.5 E5:.5 E5:1 E5:1 | E5:.5 Eb5:.5 E5:.5 Ab5:.5 F#5:.5 Bb4:.5
            B4:1 R:2
            D5:2 C5:.5 B4:.5 | Ab4:2 A4:.5 C5:.5 | G5:1 R:1 G5:1 | G5:3 | G4:2 F#4:.5 E4:.5 | C#4:2 D4:.5 F#4:.5
            E5:1 R:1 E5:1 | E5:3
            D5:2 C5:.5 B4:.5 | Ab4:2 A4:.5 C5:.5 | G5:1 R:1 G5:1 | G5:3 | G4:2 F#4:.5 E4:.5 | C#4:2 D4:.5 F#4:.5
            E5:1 R:1 D5:1 | G5:1 R:2
            """,
        chords: """
            G:3 G:3 G:3 Am:3 D:3 D:3 D:3 G:3 | G:3 G:3 G:3 B:3 B:3 F#:3 F#:3 B:3
            G:3 Am:3 Am:3 G:3 G:3 A:3 D:3 Em:3 | G:3 Am:3 Am:3 G:3 G:3 A:3 D:3 G:3
            """)

    static let desJahresLetzteStunde = Carol(
        id: .desJahresLetzteStunde, title: "Des Jahres letzte Stunde", origin: "Johann Abraham Peter Schulz, 1784",
        beatsPerMinute: 96,
        melody: """
            Bb3:1 | Eb4:1 G4:1 Bb4:1 Bb4:1 | Bb4:2 G4:1 F4:.5 Eb4:.5 | F4:1 F4:1 F4:1 Bb3:1 | G4:2 R:1 Eb4:1
            G4:1 Bb4:1 Eb5:1 Eb5:1 | Eb5:2 C5:1 Bb4:.5 Ab4:.5 | Bb4:1 Bb4:1 D5:1 C5:1 | Bb4:2 R:1 F4:1
            Bb4:1 C5:1 C#5:1 C#5:1 | C#5:2 C5:1 Bb4:1 | Ab4:1 G4:1 F4:1 Eb4:1 | G4:2 F4:1 Bb3:1
            Eb4:1 G4:1 Bb4:1 Bb4:1 | Eb5:1.5 Eb5:.5 Eb5:1 Eb4:1 | F4:1 G4:1 Ab4:1 G4:1 | C4:2 D4:2 | Eb4:2 R:1 Eb4:1
            G4:1 Eb4:1 Bb4:1 G4:1 | Eb5:3 Eb5:1 | Eb5:3 Eb4:1 | F4:1 G4:1 Ab4:1 G4:1 | C5:2 D4:2 | Eb4:2 R:1
            """,
        chords: """
            N:1 | Eb:4 Eb:4 Bb:4 Eb:4 | Eb:4 Ab:4 Bb:2 F:2 Bb:4
            Bbm:4 Bbm:2 Ab:2 Fm:4 Eb:2 Bb:2 | Eb:4 Eb:4 Bb:2 Eb:2 Ab:2 Bb:2 Eb:4
            Eb:4 Cm:4 Ab:4 Bb:2 Eb:2 Ab:2 Bb:2 Eb:3
            """)

    static let merryWidowWaltz = Carol(
        id: .merryWidowWaltz, title: "Merry Widow Waltz", origin: "Franz Lehár, 1905", beatsPerMinute: 132,
        melody: """
            C4:2 F4:1 | G4:2 A4:1 | C4:2 F4:1 | G4:2 A4:1 | Bb4:3 | A4:3 | G4:6
            C4:2 G4:1 | A4:2 Bb4:1 | C4:2 G4:1 | A4:2 Bb4:1 | C5:3 | Bb4:3 | A4:6
            D5:2 D5:1 | E5:2 D5:1 | C5:3 | F4:3 | Bb4:2 Bb4:1 | C5:2 Bb4:1 | A4:6
            G4:2 G4:1 | A4:2 G4:1 | C5:2 A4:1 | F4:2 D4:1 | F4:3 | G4:3 | F4:6
            """,
        chords: """
            F:3 C:3 F:3 C:3 Gm:3 F:3 C:3 C:3 | C:3 C:3 C:3 C:3 F:3 C:3 F:3 F:3
            Bb:3 C:3 F:3 Dm:3 Gm:3 C:3 A:3 A:3 | C:3 C:3 F:3 Dm:3 Bb:3 C:3 F:3 F:3
            """)

    static let aGuidNewYear = Carol(
        id: .aGuidNewYear, title: "A Guid New Year to Ane an' A'", origin: "Alexander Hume, before 1859",
        beatsPerMinute: 138,
        melody: """
            A4:1 | D5:1 F#5:1 D5:1.5 A4:.5 | G4:.5 F#4:.5 E4:.5 D4:.5 A4:1.5 A4:.5 | B4:1 G4:1 D5:1.5 F#4:.5
            F#4:2 E4:1 R:.5 A4:.5
            D5:1 F#5:1 D5:1.5 A4:.5 | G4:.5 F#4:.5 E4:.5 D4:.5 A4:1.5 A4:.5 | B4:.5 D5:1.5 C#5:1 E5:1 | D5:3 C#5:1
            D5:1.5 C#5:.5 B4:1 A4:1 | G4:1.5 G4:.5 F#4:1 F#4:1 | B4:1.5 C#5:.5 D5:1 C#5:1 | B4:2 R:1 C#5:1
            D5:1.5 C#5:.5 B4:1 A4:1 | Ab4:1 B4:1 E5:1.5 D5:.5 | C#5:.5 E5:1.5 E5:.75 D5:.25 B4:.75 C#5:.25 | A4:3 A4:1
            D5:1 F#5:1 D5:1.5 A4:.5 | G4:.5 F#4:.5 E4:.5 D4:.5 A4:1.5 A4:.5 | B4:.5 G4:1.5 D5:1.5 F#4:.5
            F#4:2 E4:1 R:.5 A4:.5
            D5:1 F#5:1 D5:1.5 A4:.5 | G4:.5 F#4:.5 E4:.5 D4:.5 A4:1.5 A4:.5 | B4:.5 D5:1.5 C#5:1 E5:1 | D5:3
            """,
        chords: """
            N:1 | D:4 G:2 D:2 G:2 D:2 D:2 A:2 | D:4 G:2 D:2 G:2 A:2 D:4
            D:2 G:2 G:2 D:2 Em:2 F#:2 Bm:4 | D:2 G:2 E:4 A:2 E:2 A:4
            D:4 G:2 D:2 G:2 D:2 D:2 A:2 | D:4 G:2 D:2 G:2 A:2 D:3
            """)

    static let nunDanket = Carol(
        id: .nunDanket, title: "Nun danket alle Gott", origin: "Johann Crüger, 1647", beatsPerMinute: 100,
        melody: """
            D5:1 | D5:1 D5:1 E5:1 E5:1 | D5:3 B4:1 | C5:1 B4:1 A4:1 B4:.5 C5:.5 | A4:2 G4:1 D5:1
            D5:1 D5:1 E5:1 E5:1 | D5:3 B4:1 | C5:1 B4:1 A4:1 B4:.5 C5:.5 | A4:2 G4:1 A4:1
            A4:1 A4:1 B4:1 B4:1 | A4:3 A4:1 | B4:.5 C#5:.5 D5:1 D5:1 C#5:1 | D5:3 D5:1
            E5:1 D5:1 C5:1 B4:1 | C5:3 B4:1 | A4:1 B4:.5 C5:.5 A4:1.5 G4:.5 | G4:3
            """,
        chords: """
            N:1 | G:2 C:2 G:4 Am:1 G:1 D:2 D:2 G:2 | G:2 C:2 G:4 Am:1 G:1 D:2 D:2 G:2
            D:2 G:2 D:4 G:1 D:1 A:2 D:4 | C:1 G:1 Am:1 G:1 Am:3 G:1 D:4 G:3
            """)

    static let theOldYear = Carol(
        id: .theOldYear, title: "The Old Year Now Away Is Fled", origin: "English traditional, 1580",
        beatsPerMinute: 270,
        melody: """
            D4:1 | F4:2 G4:1 A4:1.5 Bb4:.5 A4:1 | G4:2 E4:1 C4:1.5 D4:.5 E4:1 | F4:2 D4:1 D4:1.5 C#4:.5 D4:1
            E4:2 C#4:1 A3:2 D4:1
            F4:2 G4:1 A4:1.5 Bb4:.5 A4:1 | G4:2 E4:1 C4:1.5 D4:.5 E4:1 | F4:1.5 E4:.5 D4:1 C#4:1.5 B3:.5 C#4:1
            D4:3 D4:2 C5:1
            C5:2 C5:1 C5:1.5 Bb4:.5 A4:1 | G4:2 E4:1 C4:1.5 D4:.5 E4:1 | F4:2 D4:1 D4:1.5 C#4:.5 D4:1
            E4:2 C#4:1 A3:2 C5:1
            C5:2 C5:1 C5:1.5 Bb4:.5 A4:1 | G4:2 E4:1 C4:1.5 D4:.5 E4:1 | F4:1.5 E4:.5 D4:1 C#4:1.5 B3:.5 C#4:1
            D4:3 D4:2
            """,
        chords: """
            N:1 | Dm:6 C:6 Dm:6 A:6 | Dm:6 C:6 Bb:3 A:3 Dm:6 | F:6 C:6 Dm:6 A:6 | F:6 C:6 Bb:3 A:3 Dm:5
            """)

    static let berlinerLuft = Carol(
        id: .berlinerLuft, title: "Berliner Luft", origin: "Paul Lincke, 1904", beatsPerMinute: 126,
        melody: """
            G4:1.5 F#4:.5 | G4:.5 Eb5:.5 G4:.5 D5:.5 | C5:.5 R:.5 C5:.5 R:.5 | C5:.5 R:1.5
            G4:1.5 F#4:.5 | G4:.5 Eb5:.5 G4:.5 D5:.5 | C5:.5 R:.5 C5:.5 R:.5 | C5:.5 R:1.5
            C5:1.5 Bb4:.5 | Ab4:.5 G4:.5 F4:.5 E4:.5 | G4:.5 R:.5 G4:.5 R:.5 | G4:.5 R:.5 F4:.75 E4:.25
            G4:.5 R:.5 G4:.5 R:.5 | G4:.5 R:.5 F4:.75 D4:.25 | F4:.5 R:.5 F4:.5 R:.5 | F4:.5 Eb4:.5 F4:.5 F#4:.5
            G4:1.5 F#4:.5 | G4:.5 Eb5:.5 G4:.5 D5:.5 | C5:.5 R:.5 C5:.5 R:.5 | C5:.5 R:1.5
            G4:1.5 F#4:.5 | G4:.5 Eb5:.5 G4:.5 D5:.5 | C5:.5 R:.5 C5:.5 R:.5 | C5:.5 R:1.5
            C5:1.5 Bb4:.5 | Ab4:.5 G4:.5 F4:.5 E4:.5 | G4:.5 R:.5 G4:.5 R:.5 | G4:.5 R:.5 F4:.75 G4:.25
            Ab4:1 Bb4:1 | C5:1 D5:1 | Eb5:2 | Eb5:.5 R:1.5
            """,
        chords: """
            Eb:4 Eb:4 Eb:4 Bb:4 | Bb:4 Eb:4 Eb:4 Bb:4 | Eb:4 Eb:4 Eb:4 Bb:4 | Bb:4 Eb:4 Bb:4 Eb:4
            """)

    static let canCan = Carol(
        id: .canCan, title: "Can-can", origin: "Jacques Offenbach, 1858", beatsPerMinute: 168,
        melody: """
            G4:2 A4:.5 C5:.5 B4:.5 A4:.5 | D5:1 D5:1 D5:.5 E5:.5 B4:.5 C5:.5 | A4:1 A4:1 A4:.5 C5:.5 B4:.5 A4:.5
            G4:.5 G5:.5 F#5:.5 E5:.5 D5:.5 C5:.5 B4:.5 A4:.5
            G4:2 A4:.5 C5:.5 B4:.5 A4:.5 | D5:1 D5:1 D5:.5 E5:.5 B4:.5 C5:.5 | A4:1 A4:1 A4:.5 C5:.5 B4:.5 A4:.5
            G4:.5 D5:.5 A4:.5 B4:.5 G4:1 R:1
            """,
        chords: """
            G:2 D:2 G:4 D:4 G:2 D:2 | G:2 D:2 G:4 D:4 G:1 D:1 G:2
            """)
}
