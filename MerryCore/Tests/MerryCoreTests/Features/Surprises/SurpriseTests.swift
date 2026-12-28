import Foundation
import Testing

@testable import MerryCore

struct AdventSundaysTests {
    @Test(arguments: [
        (day(2026, 11, 28), 4), (day(2026, 11, 29), 1), (day(2026, 12, 5), 1), (day(2026, 12, 6), 2),
        (day(2026, 12, 13), 3), (day(2026, 12, 19), 3), (day(2026, 12, 20), 4), (day(2026, 12, 31), 4),
        (day(2027, 1, 6), 4),
    ])
    func aCandleBurnsForEveryAdventSunday(date: Date, candles: Int) {
        #expect(AdventSundays.count(on: date, calendar: utc) == candles)
    }

    /// When Christmas Day is a Sunday, the fourth Sunday of Advent is a week before it.
    @Test func adventStartsAWeekEarlierWhenChristmasIsASunday() {
        #expect(AdventSundays.count(on: day(2022, 11, 26), calendar: utc) == 4)
        #expect(AdventSundays.count(on: day(2022, 11, 27), calendar: utc) == 1)
        #expect(AdventSundays.count(on: day(2022, 12, 18), calendar: utc) == 4)
    }

    /// When Christmas Day is a Monday, the fourth Sunday of Advent is the day before it.
    @Test func adventEndsTheDayBeforeWhenChristmasIsAMonday() {
        #expect(AdventSundays.count(on: day(2023, 12, 3), calendar: utc) == 1)
        #expect(AdventSundays.count(on: day(2023, 12, 23), calendar: utc) == 3)
        #expect(AdventSundays.count(on: day(2023, 12, 24), calendar: utc) == 4)
    }

    @Test func aPerformanceCountsTheCandlesOnTheDayItStarts() {
        let performance = Performance(surprise: .cat, start: day(2026, 12, 12, hour: 23), calendar: utc)
        #expect(performance.adventSundays == 2)
    }

    /// On 1 January it's the year that has just begun, and in the middle of the year the next one.
    @Test(arguments: [
        (day(2026, 12, 28), 2027), (day(2026, 12, 31, hour: 23), 2027), (day(2027, 1, 1, hour: 0), 2027),
        (day(2027, 1, 2), 2028), (day(2029, 6, 15), 2030),
    ])
    func aPerformanceKnowsTheNewYear(date: Date, year: Int) {
        #expect(Performance(surprise: .cat, start: date, calendar: utc).newYear == year)
    }
}

struct SurpriseCategoryTests {
    @Test func onlySurprisesThatPlayWithTheLightsNeedThem() {
        let players: Set<Surprise> = [.burnedOutBulb, .cat, .christmasPickle, .drone, .nutcracker, .champagne]
        #expect(Set(Surprise.allCases.filter(\.needsGarland)) == players)
    }

    @Test func everySurpriseIsInItsCategory() {
        let christmas: Set<Surprise> = [.sleigh, .gingerbreadChase, .train, .stuckInChimney, .drone]
        let german: Set<Surprise> = [
            .nutcracker, .smokerMan, .candlePyramid, .nikolausBoots, .christkind, .adventWreath, .candleArch,
            .christmasPickle,
        ]
        let newYear: Set<Surprise> = [
            .fireworks, .champagne, .tigerRug, .leadPouring, .tableForOne, .tigersTurn, .oldYear, .pictureRockets,
        ]
        for surprise in Surprise.allCases {
            let expected: SurpriseCategory =
                christmas.contains(surprise)
                ? .christmas : german.contains(surprise) ? .german : newYear.contains(surprise) ? .newYear : .winter
            #expect(surprise.category == expected, "\(surprise)")
        }
    }
}

struct DeckTests {
    private static let winter = Surprise.allCases.filter { $0.category == .winter }

    private enum Turn { case deal(from: [Surprise]), ask(Surprise) }

    /// Deals, surprises the user asks for in between, which the deck discards, and changes of what can turn up.
    private static func session(_ random: inout SeededRandom) -> (seed: UInt64, turns: [Turn]) {
        var pool = Surprise.allCases
        let turns = (0..<random.int(1...40)).map { _ in
            if random.bool(0.1) { pool = random.pick([Surprise.allCases, winter]) }
            return random.bool(0.8) ? Turn.deal(from: pool) : .ask(random.pick(Surprise.allCases))
        }
        return (random.next(), turns)
    }

    /// Also across decks: a new deck must not start with the card that ended the old one.
    @Test func noSurpriseComesRightAfterItself() {
        let threeDecks = (
            seed: UInt64(0),
            turns: [Turn](repeating: .deal(from: Surprise.allCases), count: Surprise.allCases.count * 3)
        )
        // Each change starts a new deck, so many of them would repeat the last card without the rule.
        let changes = (
            seed: UInt64(0),
            turns: (0..<200).map { Turn.deal(from: $0.isMultiple(of: 2) ? Self.winter : Surprise.allCases) }
        )
        forAll(seed: 11, edges: [threeDecks, changes], Self.session) { session in
            var random = SeededRandom(seed: session.seed)
            var deck = Deck<Surprise>()
            var last: Surprise?
            return session.turns.allSatisfy { turn in
                let surprise: Surprise
                switch turn {
                case .ask(let asked):
                    deck.discard(asked)
                    surprise = asked
                case .deal(let pool):
                    surprise = deck.deal(from: pool, using: &random)
                    guard surprise != last, pool.contains(surprise) else { return false }
                }
                last = surprise
                return true
            }
        }
    }

    @Test func theDeckStartsAgainWhenOtherSurprisesFit() {
        var random = SeededRandom(seed: 1)
        var deck = Deck<Surprise>()
        for _ in 0..<5 { _ = deck.deal(from: Self.winter, using: &random) }
        let all = (0..<Surprise.allCases.count).map { _ in deck.deal(from: Surprise.allCases, using: &random) }
        #expect(Set(all) == Set(Surprise.allCases))
    }

    @Test func aSurpriseTheUserAskedForLeavesTheDeck() throws {
        var random = SeededRandom(seed: 1)
        var deck = Deck<Surprise>()
        let first = deck.deal(from: Surprise.allCases, using: &random)
        let asked = try #require(Surprise.allCases.first { $0 != first })
        deck.discard(asked)
        let rest = (0..<Surprise.allCases.count - 2).map { _ in deck.deal(from: Surprise.allCases, using: &random) }
        #expect(Set(rest) == Set(Surprise.allCases).subtracting([first, asked]))
    }
}

@MainActor
struct SurpriseStoreTests {
    private let atChristmas = Surprise.allCases.filter { $0.category != .newYear }
    private let atNewYear = Surprise.allCases.filter { [.winter, .newYear].contains($0.category) }
    private let start = day(2026, 12, 16)

    private func store(_ preferences: InMemoryPreferences = InMemoryPreferences()) -> SurpriseStore {
        SurpriseStore(
            preferences: preferences, occasions: OccasionStore(preferences: preferences, calendar: utc), now: start,
            seed: 4, calendar: utc)
    }

    /// What "Surprise me" brings on a day, one after the other.
    private func surprises(_ count: Int, from store: SurpriseStore, on date: Date) -> [Surprise] {
        (0..<count).compactMap { _ in
            store.play(now: date)
            return store.performance?.surprise
        }
    }

    @Test func eachOccasionDealsItsOwnSurprisesAndTheWinterOnes() {
        let store = store()
        #expect(Set(surprises(atChristmas.count, from: store, on: day(2026, 12, 26))) == Set(atChristmas))
        let newYear = surprises(atNewYear.count * 2, from: store, on: day(2026, 12, 27))
        #expect(Set(newYear.prefix(atNewYear.count)) == Set(atNewYear))
        #expect(Set(newYear.suffix(atNewYear.count)) == Set(atNewYear))
        #expect(Set(surprises(atChristmas.count, from: store, on: day(2027, 1, 2))) == Set(atChristmas))
    }

    @Test func theSwitchKeepsTheChristmasSurprisesAtNewYear() {
        let store = store()
        let newYear = day(2026, 12, 28)
        _ = surprises(3, from: store, on: newYear)
        store.keepsChristmas = true
        #expect(Set(surprises(Surprise.allCases.count, from: store, on: newYear)) == Set(Surprise.allCases))
        #expect(SurpriseCategory.allCases.allSatisfy { store.turnsUp($0, on: newYear) })
    }

    @Test func aCategoryTurnsUpDuringItsOccasion() {
        let store = store()
        func categories(on date: Date) -> Set<SurpriseCategory> {
            Set(SurpriseCategory.allCases.filter { store.turnsUp($0, on: date) })
        }
        #expect(categories(on: day(2026, 12, 26)) == [.christmas, .german, .winter])
        #expect(categories(on: day(2026, 12, 27)) == [.newYear, .winter])
    }

    @Test func aSurpriseThatPlaysGoesOnWhenNewYearBegins() {
        let store = store()
        let midnight = day(2026, 12, 27, hour: 0)
        store.play(.train, now: midnight.addingTimeInterval(-5))
        store.tick(now: midnight.addingTimeInterval(5))
        #expect(store.performance?.surprise == .train)
    }

    @Test func theUserCanAskForAChristmasSurpriseAtNewYear() {
        let store = store()
        store.play(.sleigh, now: day(2026, 12, 28))
        #expect(store.performance?.surprise == .sleigh)
    }

    /// `SurprisePace` was saved alone before there was a switch.
    @Test func thePaceSavedBeforeTheSwitchSurvives() {
        let preferences = InMemoryPreferences()
        preferences.set(Data("\"rarely\"".utf8), for: "surprises")
        let store = store(preferences)
        #expect(store.pace == .rarely)
        #expect(!store.keepsChristmas)
        store.keepsChristmas = true
        #expect(self.store(preferences).pace == .rarely)
        #expect(self.store(preferences).keepsChristmas)
    }

    /// In the store's calendar it is still Saturday, the day before the second Sunday of Advent.
    @Test func aShowCountsTheAdventSundaysInTheStoresCalendar() {
        let store = store()
        store.play(.adventWreath, now: day(2026, 12, 5, hour: 23))
        #expect(store.performance?.adventSundays == 1)
    }

    @Test func theFirstSurpriseComesWithinAMinute() {
        let store = store()
        store.tick(now: start.addingTimeInterval(30))
        #expect(store.performance == nil)
        store.tick(now: start.addingTimeInterval(60))
        #expect(store.performance != nil)
    }

    @Test func everySurpriseComesUpBeforeOneRepeats() {
        let store = store()
        var seen: [Surprise] = []
        var now = start
        while seen.count < atChristmas.count * 2 {
            now += 1
            let before = store.performance
            store.tick(now: now)
            if before == nil, let performance = store.performance { seen.append(performance.surprise) }
        }
        #expect(Set(seen.prefix(atChristmas.count)) == Set(atChristmas))
        for (first, second) in zip(seen, seen.dropFirst()) { #expect(first != second) }
    }

    /// Other surprises in between don't use up a fortune.
    @Test func everyFortuneComesUpBeforeOneRepeats() {
        let store = store()
        let fortunes = Fortune.allCases.map { _ in
            store.play(.leadPouring, now: start)
            let fortune = store.performance?.fortune
            store.play(.cat, now: start)
            return fortune
        }
        #expect(Set(fortunes) == Set(Fortune.allCases))
    }

    @Test func aShowEndsAfterItsDuration() {
        let store = store()
        store.play(.cat, now: start)
        store.tick(now: start.addingTimeInterval(Surprise.cat.duration - 0.1))
        #expect(store.performance?.surprise == .cat)
        store.tick(now: start.addingTimeInterval(Surprise.cat.duration))
        #expect(store.performance == nil)
    }

    // MARK: Stopping

    @Test func aStoppedShowStandsStillAndGoesAway() throws {
        let store = store()
        #expect(!store.canStop)
        // Dates this close to the reference date are exact enough to compare.
        let stop = Date(timeIntervalSinceReferenceDate: 0)
        store.play(.cat, now: stop.addingTimeInterval(-4))
        #expect(store.canStop)
        #expect(try #require(store.performance).sinceStop(at: stop) == nil)
        store.stop(now: stop)
        #expect(!store.canStop)
        store.tick(now: stop.addingTimeInterval(Performance.farewell - 0.1))
        let performance = try #require(store.performance)
        #expect(performance.elapsed(at: stop.addingTimeInterval(0.5)) == 4)
        #expect(performance.sinceStop(at: stop.addingTimeInterval(0.5)) == 0.5)
        store.tick(now: stop.addingTimeInterval(Performance.farewell))
        #expect(store.performance == nil)
    }

    @Test func onlyTheFirstStopCounts() {
        let store = store()
        store.play(.cat, now: start)
        store.stop(now: start.addingTimeInterval(4))
        store.stop(now: start.addingTimeInterval(4.5))
        #expect(store.performance?.stoppedAt == start.addingTimeInterval(4))
    }

    /// The show would have ended a moment later, but it needs all of its time to go away.
    @Test func aShowThatIsStoppedNearItsEndGoesAwayToo() {
        let store = store()
        store.play(.cat, now: start)
        store.stop(now: start.addingTimeInterval(Surprise.cat.duration - 0.1))
        store.tick(now: start.addingTimeInterval(Surprise.cat.duration + 0.1))
        #expect(store.performance != nil)
    }

    @Test func theNextSurpriseWaitsAfterAStop() throws {
        let store = store()
        store.play(.cat, now: start)
        store.stop(now: start.addingTimeInterval(1))
        let gone = start.addingTimeInterval(2)
        store.tick(now: gone)
        store.tick(now: gone)
        let wait = try #require(store.pace.wait)
        store.tick(now: gone.addingTimeInterval(wait.lowerBound - 1))
        #expect(store.performance == nil)
        store.tick(now: gone.addingTimeInterval(wait.upperBound))
        #expect(store.performance != nil)
    }

    /// `Season` ticks with the time of the Mac, which can be corrected backward right after a stop.
    @Test func aStoppedShowGoesWhenTheClockStepsBack() {
        let store = store()
        store.play(.cat, now: start)
        store.stop(now: start.addingTimeInterval(5))
        let corrected = start.addingTimeInterval(4.5)
        store.tick(now: corrected)
        #expect(store.performance != nil)
        store.tick(now: start.addingTimeInterval(3))
        #expect(store.performance == nil)
    }

    @Test func nothingHappensByItselfWhenTheUserWantsToAsk() {
        let preferences = InMemoryPreferences()
        store(preferences).pace = .never
        let store = store(preferences)
        store.tick(now: start.addingTimeInterval(100_000))
        #expect(store.performance == nil)
        store.play(now: start)
        #expect(store.performance != nil)
    }

    @Test func quietTimeHoldsSurprisesBack() {
        let store = store()
        store.tick(now: start.addingTimeInterval(60), isQuiet: true)
        store.tick(now: start.addingTimeInterval(61))
        #expect(store.performance == nil)
    }

    // MARK: Midnight

    private let midnight = day(2027, 1, 1, hour: 0)

    /// Whether the fireworks play after a tick some seconds after New Year's midnight.
    private func fireworks(_ store: SurpriseStore, after seconds: Double, isQuiet: Bool = false) -> Bool {
        store.noticeMidnight(now: midnight.addingTimeInterval(seconds), isQuiet: isQuiet)
        return store.performance?.surprise == .fireworks
    }

    @Test func theYearBeginsWithFireworks() {
        let store = store()
        #expect(!fireworks(store, after: -0.1))
        #expect(fireworks(store, after: 0))
        #expect(store.performance?.start == midnight)
    }

    @Test(arguments: [day(2026, 12, 31, hour: 0), day(2027, 1, 2, hour: 0), day(2026, 12, 25, hour: 0)])
    func otherMidnightsAreQuiet(date: Date) {
        let store = store()
        store.noticeMidnight(now: date, isQuiet: false)
        #expect(store.performance == nil)
    }

    @Test(arguments: OccasionChoice.allCases)
    func theFireworksComeWhateverTheUserCelebrates(choice: OccasionChoice) {
        let preferences = InMemoryPreferences()
        OccasionStore(preferences: preferences, calendar: utc).choice = choice
        #expect(fireworks(store(preferences), after: 0))
    }

    @Test func theFireworksReplaceAnotherSurprise() {
        let store = store()
        store.play(.cat, now: midnight.addingTimeInterval(-2))
        #expect(!fireworks(store, after: -1))
        #expect(fireworks(store, after: 0))
    }

    @Test func aClockThatStepsBackBringsNoSecondFireworks() {
        let store = store()
        #expect(fireworks(store, after: 0))
        store.end()
        #expect(!fireworks(store, after: -SurpriseStore.clockCorrection))
        #expect(!fireworks(store, after: 0))
        store.noticeMidnight(now: day(2028, 1, 1, hour: 0), isQuiet: false)
        #expect(store.performance?.surprise == .fireworks)
    }

    /// Somebody set it ahead to see the fireworks.
    @Test func aClockThatWasFarAheadDoesNotCancelTheRealMidnight() {
        let store = store()
        #expect(fireworks(store, after: 0))
        store.end()
        #expect(!fireworks(store, after: -SurpriseStore.clockCorrection - 1))
        #expect(fireworks(store, after: 0))
    }

    @Test func fireworksThatWouldComeTooLateDoNotCome() {
        #expect(fireworks(store(), after: SurpriseStore.midnightPatience - 0.1))
        #expect(!fireworks(store(), after: SurpriseStore.midnightPatience))
    }

    @Test func fireworksThatWereHeldBackDoNotComeLater() {
        let store = store()
        #expect(!fireworks(store, after: 0, isQuiet: true))
        #expect(!fireworks(store, after: 1))
    }

    @Test func noFireworksComeByThemselvesWhenTheUserWantsToAsk() {
        let store = store()
        store.pace = .never
        #expect(!fireworks(store, after: 0))
    }
}

struct SurpriseWordingTests {
    @Test(arguments: [
        Surprise.allCases.map(\.name), Surprise.allCases.map(\.blurb), SurprisePace.allCases.map(\.name),
        SurpriseCategory.allCases.map(\.name), Fortune.allCases.map(\.name), Fortune.allCases.map(\.meaning),
    ])
    func everyChoiceReadsDifferently(texts: [String]) {
        expectDistinctWording(texts)
    }
}
