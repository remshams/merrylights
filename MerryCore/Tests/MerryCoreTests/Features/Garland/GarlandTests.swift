import CoreGraphics
import Foundation
import Testing

@testable import MerryCore

struct GarlandTests {
    private let screen = CGSize(width: 1920, height: 1080)

    /// One change the workshop makes to a garland.
    enum Edit {
        case hang(Charm, at: Garland.Spot, position: Int?)
        case takeDown(Charm, at: Garland.Spot, index: Int)
        case move(Charm, from: Garland.Spot, index: Int, to: Garland.Spot, position: Int)
        case takeDownAll(Charm)
    }

    private static let charms = [
        Charm.builtIn(.bell), .builtIn(.holly), .builtIn(.standardBulb),
        .custom(UUID(uuid: (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16))),
    ]
    private static let spots =
        Garland.Side.allCases.map(Garland.Spot.side) + Garland.Corner.allCases.map(Garland.Spot.corner)

    /// Mostly hangs charms, so the sides fill up, and refers to charms and places that may not be there.
    private static func edits(_ random: inout SeededRandom) -> [Edit] {
        (0..<random.int(1...60)).map { _ in
            let charm = random.pick(charms)
            let spot = random.pick(spots)
            switch random.int(0...19) {
            case 0...11: return .hang(charm, at: spot, position: random.bool(0.2) ? nil : random.int(-1...9))
            case 12...14: return .takeDown(charm, at: spot, index: random.int(-1...8))
            case 15...18:
                return .move(
                    charm, from: spot, index: random.int(-1...8), to: random.pick(spots), position: random.int(-1...9))
            default: return .takeDownAll(charm)
            }
        }
    }

    /// Applies an edit, or returns nil when the edit breaks a rule of the workshop.
    private static func applying(_ edit: Edit, to before: Garland) -> Garland? {
        var after = before
        switch edit {
        case .hang(let charm, let spot, let position):
            let end = before.charms(at: spot).count
            guard after.hang(charm, at: spot, position: position) else {
                return before.hasRoom(at: spot) || after != before ? nil : after
            }
            let charms = after.charms(at: spot)
            guard case .side = spot else { return charms == [charm] ? after : nil }
            // Without a position the charm goes to the end. Outside the pattern it goes to one of the ends.
            let place = position ?? end
            let isPlaced = (0...end).contains(place) ? charms[place] == charm : charms.contains(charm)
            return charms.count == end + 1 && isPlaced ? after : nil
        case .takeDown(let charm, let spot, let index):
            let charms = before.charms(at: spot)
            let isThere = charms.indices.contains(index) && charms[index] == charm
            guard after.takeDown(charm, at: spot, index: index) == isThere else { return nil }
            guard isThere else { return after == before ? after : nil }
            return after.charms(at: spot).count == charms.count - 1 ? after : nil
        case .move(let charm, let origin, let index, let spot, let position):
            let charms = before.charms(at: origin)
            let canMove =
                charms.indices.contains(index) && charms[index] == charm
                && (origin == spot || before.hasRoom(at: spot))
            guard after.move(charm, from: origin, index: index, to: spot, position: position) == canMove else {
                return nil
            }
            guard canMove else { return after == before ? after : nil }
            if origin == spot {
                return after.charms(at: spot).map(\.token).sorted() == charms.map(\.token).sorted() ? after : nil
            }
            return after.charms(at: spot).contains(charm) && after.charms(at: origin).count == charms.count - 1
                ? after : nil
        case .takeDownAll(let charm):
            after.takeDownAll(charm)
            return spots.allSatisfy { after.charms(at: $0) == before.charms(at: $0).filter { $0 != charm } }
                ? after : nil
        }
    }

    @Test func everyEditKeepsTheRulesOfTheWorkshop() {
        let bell = Charm.builtIn(.bell)
        let holly = Charm.builtIn(.holly)
        let fullSide =
            Array(repeating: Edit.hang(bell, at: .side(.left), position: 0), count: 6) + [
                .move(bell, from: .side(.left), index: 0, to: .side(.left), position: 5),
                .hang(holly, at: .side(.top), position: nil),
                .move(holly, from: .side(.top), index: 0, to: .side(.left), position: 0),
            ]
        let corner: [Edit] = [
            .hang(bell, at: .corner(.topLeft), position: nil),
            .hang(.builtIn(.holly), at: .corner(.topLeft), position: 0),
            .takeDown(.builtIn(.holly), at: .corner(.topLeft), index: 0),
        ]
        forAll(seed: 5, edges: [fullSide, corner], Self.edits) { edits in
            var garland = Garland()
            for edit in edits {
                guard let next = Self.applying(edit, to: garland),
                    Garland.Side.allCases.allSatisfy({ next.pattern(on: $0).count <= $0.capacity })
                else { return false }
                garland = next
            }
            return (try? JSONDecoder().decode(Garland.self, from: JSONEncoder().encode(garland))) == garland
        }
    }

    @Test func everyCharmSurvivesItsToken() {
        forAll(seed: 6, edges: CharmKind.allCases.map(Charm.builtIn)) { random in
            let bytes = (0..<16).map { _ in UInt8(random.int(0...255)) }
            return random.bool(0.3)
                ? .builtIn(random.pick(CharmKind.allCases)) : .custom(NSUUID(uuidBytes: bytes) as UUID)
        } holds: {
            Charm(token: $0.token) == $0
        }
    }

    /// The 1995 Bulb Factory held 6 and 4, and the sides here hold a few more.
    @Test func theSidesHoldEightAndFiveCharms() {
        let full = Garland.Side.allCases.map { side in
            var garland = Garland()
            while garland.hang(.builtIn(.bell), at: .side(side)) {}
            return garland.pattern(on: side).count
        }
        #expect(full == [8, 5, 8, 5])
    }

    @Test func aPositionOutsideThePatternMeansItsNearestEnd() {
        var garland = Garland(top: [.builtIn(.bell), .builtIn(.holly)])
        garland.hang(.builtIn(.star), at: .side(.top), position: -1)
        garland.hang(.builtIn(.cocoa), at: .side(.top), position: 99)
        #expect(garland.pattern(on: .top) == [.star, .bell, .holly, .cocoa].map(Charm.builtIn))
    }

    /// Positions count the gaps between the charms before the move.
    @Test(arguments: [
        (0, 3, [CharmKind.star, .holly, .bell]), (0, 2, [.star, .bell, .holly]), (0, 1, [.bell, .star, .holly]),
        (2, 0, [.holly, .bell, .star]), (1, 1, [.bell, .star, .holly]),
    ])
    func aCharmMovesWithinItsSide(index: Int, position: Int, expected: [CharmKind]) {
        let start = [Charm.builtIn(.bell), .builtIn(.star), .builtIn(.holly)]
        var garland = Garland(top: start)
        let hasMoved = garland.move(
            start[index], from: .side(.top), index: index, to: .side(.top), position: position)
        #expect(hasMoved)
        #expect(garland.pattern(on: .top) == expected.map(Charm.builtIn))
    }

    @Test func anUnknownTokenIsNoCharm() {
        #expect(Charm(token: "custom:nonsense") == nil)
        #expect(Charm(token: "menorah") == nil)
    }

    @Test(arguments: GarlandPreset.allCases)
    func everyPresetFitsAndFillsTheScreen(preset: GarlandPreset) {
        let layout = GarlandLayout(garland: preset.garland, size: screen, charmSize: 46)
        #expect(layout.charms.count > 20)
        for charm in layout.charms {
            let center = charm.center(size: 46)
            #expect(CGRect(origin: .zero, size: screen).insetBy(dx: 10, dy: 10).contains(center))
        }
    }

    @Test func everyCornerHoldsItsCharm() {
        let corners = Dictionary(uniqueKeysWithValues: Garland.Corner.allCases.map { ($0, Charm.builtIn(.holly)) })
        let layout = GarlandLayout(garland: Garland(corners: corners), size: screen, charmSize: 50)
        // The charm's edge keeps a gap of 6 points to the side, and to the top.
        #expect(
            layout.charms.map(\.anchor) == [
                CGPoint(x: 31, y: 6), CGPoint(x: 1889, y: 6), CGPoint(x: 1889, y: 1080), CGPoint(x: 31, y: 1080),
            ])
        #expect(layout.charms.map(\.hangAngle) == [0, 0, .pi, .pi])
    }

    @Test func lightsHangOnTheSideWiresAndOtherCharmsBesideThem() throws {
        let pattern = [Charm.builtIn(.standardBulb), .builtIn(.bell)]
        let layout = GarlandLayout(garland: Garland(right: pattern, left: pattern), size: screen, charmSize: 50)
        func xs(_ side: Garland.Side, _ charm: Charm) -> Set<CGFloat> {
            Set(layout.charms.filter { $0.spot == .side(side) && $0.charm == charm }.map(\.anchor.x))
        }
        #expect(xs(.left, pattern[0]) == [3])
        #expect(xs(.left, pattern[1]) == [6])
        #expect(xs(.right, pattern[0]) == [1917])
        #expect(xs(.right, pattern[1]) == [1914])
        #expect(layout.wires.map { Set($0.map(\.x)) } == [[3], [1917]])
    }

    @Test func onlyCharmsOnTheTopWireDangle() {
        let layout = GarlandLayout(garland: GarlandPreset.classic.garland, size: screen, charmSize: 46)
        let dangling = layout.charms.filter(\.dangles)
        #expect(!dangling.isEmpty)
        #expect(dangling == layout.charms.filter { $0.spot == .side(.top) })
    }

    @Test func charmsCountClockwiseFromTheTopLeft() throws {
        let layout = GarlandLayout(garland: GarlandPreset.classic.garland, size: screen, charmSize: 46)
        #expect(layout.charms.map(\.order) == Array(0..<layout.charms.count))
        #expect(layout.charms.first?.spot == .corner(.topLeft))
        func xs(_ side: Garland.Side) -> [CGFloat] { layout.charms.filter { $0.spot == .side(side) }.map(\.anchor.x) }
        func ys(_ side: Garland.Side) -> [CGFloat] { layout.charms.filter { $0.spot == .side(side) }.map(\.anchor.y) }
        #expect(xs(.top) == xs(.top).sorted())
        #expect(ys(.right) == ys(.right).sorted())
        #expect(xs(.bottom) == xs(.bottom).sorted(by: >))
        #expect(ys(.left) == ys(.left).sorted(by: >))
    }

    @Test func thePatternRepeatsFromLeftToRightOnTheBottom() {
        let garland = Garland(bottom: [.builtIn(.snowman), .builtIn(.holly)])
        let layout = GarlandLayout(garland: garland, size: screen, charmSize: 46)
        let leftToRight = layout.charms.sorted { $0.anchor.x < $1.anchor.x }.map(\.charm)
        #expect(
            Array(leftToRight.prefix(4)) == [
                .builtIn(.snowman), .builtIn(.holly), .builtIn(.snowman), .builtIn(.holly),
            ])
    }

    @Test func lightsPointAwayFromTheirEdge() throws {
        let bulbs = [Charm.builtIn(.standardBulb)]
        let garland = Garland(top: bulbs, right: bulbs, bottom: bulbs, left: bulbs)
        let layout = GarlandLayout(garland: garland, size: screen, charmSize: 40)
        for charm in layout.charms {
            let center = charm.center(size: 40)
            switch charm.spot {
            case .side(.top): #expect(center.y > charm.anchor.y + 19)
            case .side(.bottom): #expect(center.y < charm.anchor.y - 19)
            case .side(.left): #expect(center.x > charm.anchor.x + 19)
            case .side(.right): #expect(center.x < charm.anchor.x - 19)
            case .corner: Issue.record("No corner was decorated")
            }
        }
        #expect(layout.wires.count == 4)
    }

    @Test func bulbsHangOnTheWire() throws {
        let layout = GarlandLayout(garland: Garland(top: [.builtIn(.standardBulb)]), size: screen, charmSize: 46)
        let wire = try #require(layout.wires.first)
        for charm in layout.charms {
            let nearest = try #require(wire.min { abs($0.x - charm.anchor.x) < abs($1.x - charm.anchor.x) })
            #expect(abs(nearest.y - charm.anchor.y) < 2)
        }
    }

    @Test func theTopWireRunsThroughTheCharmsOnTop() throws {
        let layout = GarlandLayout(garland: Garland(top: [.builtIn(.bell)]), size: screen, charmSize: 46)
        let top = layout.charms.filter(\.dangles)
        try #require(top.count > 4)
        for charm in top { #expect(try #require(layout.topWireY(at: charm.anchor.x)) == charm.anchor.y) }
        let between = (top[0].anchor.x + top[1].anchor.x) / 2
        #expect(try #require(layout.topWireY(at: between)) > top[0].anchor.y)
    }

    @Test func aGarlandWithoutCharmsOnTopHasNoTopWire() {
        let layout = GarlandLayout(garland: Garland(left: [.builtIn(.bell)]), size: screen, charmSize: 46)
        #expect(layout.topWireY(at: 100) == nil)
    }

    @Test func aScreenTooSmallForACharmStaysBare() {
        let layout = GarlandLayout(
            garland: Garland(top: [.builtIn(.bell)]), size: CGSize(width: 50, height: 50), charmSize: 46)
        #expect(layout.charms.isEmpty)
    }

    @Test func aPushedCharmSwings() {
        var swing = Swing()
        swing.push(4)
        swing.advance(by: 0.1, wind: 0)
        #expect(swing.angle > 0.1)
    }

    @Test(arguments: [100.0, -100])
    func aCharmBouncesOnTheSideItWasPushedTo(push: Double) {
        var swing = Swing()
        swing.push(push)
        swing.advance(by: 0.2, wind: 0)
        #expect((push > 0 ? swing.angle : -swing.angle) > 0.5)
    }

    /// Frames of a charm: sometimes a push, then wind for a while. A frame can come late.
    private static func gusts(_ random: inout SeededRandom) -> [(push: Double, seconds: Double, wind: Double)] {
        (0..<random.int(1...40)).map { _ in
            (
                random.bool(0.3) ? random.double(-100...100) : 0, random.pick([1.0 / 120, 1.0 / 60, 1.0 / 30, 0.5, 5]),
                random.double(-60...60)
            )
        }
    }

    @Test func aCharmNeverSwingsPastItsLimit() {
        forAll(seed: 7, edges: [Array(repeating: (100, 5, 0), count: 50)], Self.gusts) { frames in
            var swing = Swing()
            return frames.allSatisfy { frame in
                swing.push(frame.push)
                swing.advance(by: frame.seconds, wind: frame.wind)
                return abs(swing.angle) <= Swing.limit
            }
        }
    }

    @Test func aCharmComesToRestWhenTheWindStops() {
        forAll(seed: 8, Self.gusts) { frames in
            var swing = Swing()
            for frame in frames {
                swing.push(frame.push)
                swing.advance(by: frame.seconds, wind: frame.wind)
            }
            swing.advance(by: 30, wind: 0)
            return abs(swing.angle) < 0.002
        }
    }
}

@MainActor
struct GarlandStoreTests {
    private let preferences = InMemoryPreferences()
    private let pictures = FakePictures()

    private func store(on date: Date = day(2026, 12, 16), choice: OccasionChoice = .automatic) -> GarlandStore {
        let occasions = OccasionStore(preferences: InMemoryPreferences(), calendar: utc)
        occasions.choice = choice
        return GarlandStore(
            preferences: preferences, pictures: pictures, occasions: occasions, now: date, calendar: utc)
    }

    @Test func startsWithTheClassicGarlandAndRemembersChanges() {
        let first = store()
        #expect(first.isOn)
        #expect(first.preset == .classic)
        first.apply(.candyLane)
        first.isRetro = true
        first.size = 500
        let second = store()
        #expect(second.preset == .candyLane)
        #expect(second.isRetro)
        #expect(second.size == 84)
    }

    @Test func remembersTheFadeShortcut() throws {
        #expect(store().fadeShortcut == .defaultFade)
        let shortcut = try #require(Shortcut(keyCode: 49, key: "Space", modifiers: [.option, .command, .shift]))
        store().fadeShortcut = shortcut
        #expect(store().fadeShortcut == shortcut)
    }

    @Test func remembersTheFadedOpacityWithinItsRange() {
        #expect(store().fadedOpacity == GarlandStore.defaultFadedOpacity)
        for (opacity, kept) in [
            (0.5, 0.5), (-1, GarlandStore.fadedOpacities.lowerBound), (2, GarlandStore.fadedOpacities.upperBound),
        ] {
            store().setFadedOpacity(opacity, at: 0)
            #expect(store().fadedOpacity == kept)
        }
    }

    @Test func changingTheFadedOpacityFadesTheGarlandForAMoment() {
        let store = store()
        #expect(!store.isFaded(at: 10))
        store.setFadedOpacity(0.5, at: 10)
        #expect(store.isFaded(at: 10))
        store.setFadedOpacity(0.4, at: 11)
        #expect(store.isFaded(at: 11 + GarlandStore.fadePreview - 0.01))
        #expect(!store.isFaded(at: 11 + GarlandStore.fadePreview))
        #expect(!self.store().isFaded(at: 11))
    }

    @Test func holdingTheFadedOpacityKeepsThePreviewUntilAMomentAfterLettingGo() {
        let store = store()
        store.holdFadedOpacity()
        #expect(store.isPreviewingFade(at: 100))
        #expect(store.isFaded(at: 100))
        store.releaseFadedOpacity(at: 100)
        #expect(store.isPreviewingFade(at: 100 + GarlandStore.fadePreview - 0.01))
        #expect(!store.isPreviewingFade(at: 100 + GarlandStore.fadePreview))
    }

    @Test func turningTheLightsOffEndsTheLastMomentOfThePreview() {
        let store = store()
        store.setFadedOpacity(0.5, at: 10)
        store.isOn = true
        #expect(store.isPreviewingFade(at: 10))
        store.isOn = false
        #expect(!store.isPreviewingFade(at: 10))
    }

    @Test func lettingGoOfNothingStartsNoPreview() {
        let store = store()
        store.releaseFadedOpacity(at: 10)
        #expect(!store.isPreviewingFade(at: 10))
    }

    @Test func theFadeShortcutIsNoPreview() {
        let store = store()
        store.pressFadeShortcut(at: 0)
        #expect(store.isFaded(at: 0))
        #expect(!store.isPreviewingFade(at: 0))
    }

    @Test func thePreviewLastsLongerThanAFlash() {
        #expect(GarlandStore.fadePreview > 1 / Twinkle.fastestFlashesPerSecond)
    }

    @Test func aLockedFadeOutlastsThePreview() {
        let store = store()
        store.pressFadeShortcut(at: 0)
        store.releaseFadeShortcut(at: 0.1)
        store.pressFadeShortcut(at: 0.2)
        store.releaseFadeShortcut(at: 0.3)
        store.setFadedOpacity(0.5, at: 1)
        #expect(store.isFaded(at: 100))
    }

    @Test func turningTheLightsOffEndsALockedFade() {
        let store = store()
        store.pressFadeShortcut(at: 0)
        store.releaseFadeShortcut(at: 0.1)
        store.pressFadeShortcut(at: 0.2)
        store.isOn = true
        #expect(store.fadeSwitch.isLocked)
        store.isOn = false
        #expect(!store.fadeSwitch.isLocked)
    }

    @Test func aDoubleTapWhileTheLightsAreOffOnlyHolds() {
        let store = store()
        store.isOn = false
        store.pressFadeShortcut(at: 0)
        store.releaseFadeShortcut(at: 0.1)
        store.pressFadeShortcut(at: 0.2)
        #expect(store.fadeSwitch.isHeld && !store.fadeSwitch.isLocked)
    }

    @Test func recordingNewKeysEndsALockAndStoppingKeepsTheSwitch() {
        let store = store()
        store.pressFadeShortcut(at: 0)
        store.releaseFadeShortcut(at: 0.1)
        store.pressFadeShortcut(at: 0.2)
        store.releaseFadeShortcut(at: 0.3)
        store.isRecordingFadeShortcut = false
        #expect(store.fadeSwitch.isLocked)
        store.isRecordingFadeShortcut = true
        #expect(store.fadeSwitch == FadeSwitch())
        store.pressFadeShortcut(at: 0.4)
        store.isRecordingFadeShortcut = false
        #expect(store.fadeSwitch.isHeld)
    }

    @Test func unreadableSettingsFallBackToTheDefaults() {
        preferences.set(Data("{}".utf8), for: "garland")
        #expect(store().preset == .classic)
    }

    @Test func deletingAPictureTakesItDownEverywhere() throws {
        let store = store()
        try store.addPicture(from: URL(filePath: "/tmp/Grandma.png"))
        let custom = try #require(store.customCharms.first)
        #expect(custom.name == "Grandma")
        store.garland.hang(custom.charm, at: .side(.top))
        store.garland.hang(custom.charm, at: .corner(.topLeft))
        store.removePicture(custom)
        #expect(!store.garland.pattern(on: .top).contains(custom.charm))
        #expect(store.garland.charm(in: .topLeft) == nil)
        #expect(pictures.stored.isEmpty)
        #expect(store.customCharms.isEmpty)
    }

    @Test func deletingAPictureTakesItDownFromTheGarlandOfTheOtherOccasion() throws {
        let store = store()
        try store.addPicture(from: URL(filePath: "/tmp/Grandma.png"))
        let custom = try #require(store.customCharms.first)
        store.garland.hang(custom.charm, at: .side(.top))
        store.noticeDate(day(2026, 12, 27))
        store.garland.hang(custom.charm, at: .side(.top))
        store.removePicture(custom)
        #expect(!store.garland.pattern(on: .top).contains(custom.charm))
        store.noticeDate(day(2027, 1, 2))
        #expect(!store.garland.pattern(on: .top).contains(custom.charm))
    }

    @Test func theCharmsForNewYearComeFirstDuringNewYear() {
        #expect(CharmKind.listed(during: .christmas) == CharmKind.allCases)
        let listed = CharmKind.listed(during: .newYear)
        #expect(listed.prefix(6) == [.rocket, .champagne, .clover, .luckyPig, .midnightClock, .standardBulb])
        #expect(listed.count == CharmKind.allCases.count && Set(listed) == Set(CharmKind.allCases))
    }

    @Test func eachOccasionHasAGarlandOfItsOwn() {
        store(choice: .christmas).apply(.bakery)
        #expect(store(choice: .newYear).preset == .standard(for: .newYear))
        store(choice: .newYear).garland = Garland(top: [.builtIn(.bell)])
        #expect(store(choice: .christmas).preset == .bakery)
        #expect(store(choice: .newYear).garland == Garland(top: [.builtIn(.bell)]))
        store(choice: .christmas).apply(.candyLane)
        #expect(store(choice: .newYear).garland == Garland(top: [.builtIn(.bell)]))
    }

    /// The data that a version without a New Year garland saved.
    @Test func aGarlandFromBeforeNewYearStaysTheChristmasGarland() throws {
        let old = store()
        old.apply(.silentNight)
        old.size = 60
        let saved = try #require(preferences.data(for: "garland"))
        var fields = try #require(try JSONSerialization.jsonObject(with: saved) as? [String: Any])
        #expect(fields.removeValue(forKey: "newYearGarland") != nil)
        preferences.set(try JSONSerialization.data(withJSONObject: fields), for: "garland")
        let atNewYear = store(on: day(2026, 12, 28))
        #expect(atNewYear.preset == .standard(for: .newYear))
        #expect(atNewYear.size == 60)
        atNewYear.apply(.warmWhite)
        #expect(store(on: day(2027, 1, 2)).preset == .silentNight)
        #expect(store(on: day(2026, 12, 28)).preset == .warmWhite)
    }

    @Test func theOccasionsShareTheOtherSettings() {
        let store = store()
        store.size = 60
        store.isRetro = true
        store.noticeDate(day(2026, 12, 27))
        #expect(store.size == 60 && store.isRetro)
        store.size = 30
        store.noticeDate(day(2027, 1, 2))
        #expect(store.size == 30)
    }

    /// 27 December and 2 January, to the second, and the user's choice in between.
    @Test func theGarlandSwitchesAtMidnightAndWithTheChoice() {
        let occasions = OccasionStore(preferences: InMemoryPreferences(), calendar: utc)
        let newYear = day(2026, 12, 27, hour: 0)
        let christmas = day(2027, 1, 2, hour: 0)
        let store = GarlandStore(
            preferences: preferences, pictures: pictures, occasions: occasions, now: newYear.addingTimeInterval(-60),
            calendar: utc)
        #expect(store.preset == .classic)
        store.noticeDate(newYear.addingTimeInterval(-1))
        #expect(store.preset == .classic)
        store.noticeDate(newYear)
        #expect(store.preset == .standard(for: .newYear))
        occasions.choice = .christmas
        #expect(store.preset == .classic)
        occasions.choice = .automatic
        #expect(store.preset == .standard(for: .newYear))
        store.noticeDate(christmas.addingTimeInterval(-1))
        #expect(store.preset == .standard(for: .newYear))
        store.noticeDate(christmas)
        #expect(store.preset == .classic)
        // Somebody set the clock back.
        store.noticeDate(newYear)
        #expect(store.preset == .standard(for: .newYear))
    }

    /// Every view that shows the garland would draw again with each tick.
    @Test func aTickOnTheSameDayChangesNothing() {
        let store = store()
        var changes = 0
        withObservationTracking {
            _ = store.garland
        } onChange: {
            MainActor.assumeIsolated { changes += 1 }
        }
        store.noticeDate(day(2026, 12, 16, hour: 13))
        #expect(changes == 0)
        store.noticeDate(day(2026, 12, 17))
        #expect(changes == 1)
    }

    @Test func deletingAPictureKeepsTheOthers() throws {
        let store = store()
        try store.addPicture(from: URL(filePath: "/tmp/Grandma.png"))
        try store.addPicture(from: URL(filePath: "/tmp/Grandpa.png"))
        store.removePicture(try #require(store.customCharms.first))
        #expect(store.customCharms.map(\.name) == ["Grandpa"])
        #expect(pictures.stored == Set(store.customCharms.map(\.id)))
    }

    @Test func aRejectedPictureLeavesNoCharm() {
        pictures.rejects = true
        let store = store()
        #expect(throws: FakePictures.NotAPicture.self) { try store.addPicture(from: URL(filePath: "/tmp/notes.txt")) }
        #expect(store.customCharms.isEmpty)
    }
}

struct GarlandWordingTests {
    @Test(arguments: [
        CharmKind.allCases.map(\.name), CharmKind.allCases.map(\.blurb), GarlandPreset.allCases.map(\.name),
        GarlandLevel.allCases.map(\.name),
    ])
    func everyChoiceReadsDifferently(texts: [String]) {
        expectDistinctWording(texts)
    }
}
