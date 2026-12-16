/// The built-in songs, transcribed by hand from their traditional melodies.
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
}
