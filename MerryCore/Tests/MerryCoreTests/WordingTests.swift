import Testing

@testable import MerryCore

/// The compiler makes sure that every case has a text, but not that the text was changed after copying a line.
struct WordingTests {
    @Test(arguments: [
        CharmKind.allCases.map(\.name), CharmKind.allCases.map(\.blurb),
        TwinklePattern.allCases.map(\.name), TwinklePattern.allCases.map(\.blurb),
        Surprise.allCases.map(\.name), Surprise.allCases.map(\.blurb), SurprisePace.allCases.map(\.name),
        GarlandPreset.allCases.map(\.name), GarlandLevel.allCases.map(\.name), Instrument.allCases.map(\.name),
        Carol.ID.allCases.map { Song.carol($0).title },
    ])
    func everyChoiceReadsDifferently(texts: [String]) {
        #expect(texts.count > 1)
        #expect(!texts.contains(""))
        #expect(Set(texts).count == texts.count)
    }

    @Test func aSongSaysWhereItComesFrom() {
        #expect(Song.carol(.silentNight).origin.contains("1818"))
        #expect(Song.file("My tune.mid").title == "My tune")
        #expect(Song.file("My tune.mid").origin == "Your MIDI file")
    }

    @Test func theCountdownHasAHeadlineForEveryDay() {
        #expect(ChristmasCountdown.sleeps(9).headline == "9 sleeps until Christmas")
        #expect(ChristmasCountdown.christmasEve.headline == "One more sleep!")
        #expect(ChristmasCountdown.christmasDay.headline == "Merry Christmas!")
        #expect(ChristmasCountdown.boxingDay.headline == "Leftovers day")
    }
}
