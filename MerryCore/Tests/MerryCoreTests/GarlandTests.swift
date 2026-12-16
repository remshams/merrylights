import CoreGraphics
import Foundation
import Testing

@testable import MerryCore

struct GarlandTests {
    private let screen = CGSize(width: 1920, height: 1080)

    @Test func aSideStopsAcceptingCharmsAtItsCapacity() {
        var garland = Garland()
        for _ in 0..<Garland.Side.left.capacity {
            let hasHung = garland.hang(.builtIn(.bell), at: .side(.left))
            #expect(hasHung)
        }
        let hasHungOneMore = garland.hang(.builtIn(.star), at: .side(.left))
        #expect(!hasHungOneMore)
        #expect(garland.pattern(on: .left).count == 5)
        #expect(!garland.pattern(on: .left).contains(.builtIn(.star)))
    }

    @Test func aCornerHoldsTheLastCharm() {
        var garland = Garland()
        garland.hang(.builtIn(.bell), at: .corner(.topLeft))
        garland.hang(.builtIn(.star), at: .corner(.topLeft))
        #expect(garland.charm(in: .topLeft) == .builtIn(.star))
        garland.takeDown(.builtIn(.star), at: .corner(.topLeft), index: 0)
        #expect(garland.charm(in: .topLeft) == nil)
    }

    @Test func takingDownACharmThatIsGoneDoesNothing() {
        var garland = Garland(top: [.builtIn(.bell)])
        garland.takeDown(.builtIn(.bell), at: .side(.top), index: 3)
        garland.takeDown(.builtIn(.star), at: .side(.top), index: 0)
        #expect(garland.pattern(on: .top) == [.builtIn(.bell)])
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

    @Test func aMoveWithoutRoomOrCharmChangesNothing() {
        let full = Array(repeating: Charm.builtIn(.bell), count: Garland.Side.left.capacity)
        var garland = Garland(top: [.builtIn(.star)], left: full)
        let before = garland
        let hasMoved = garland.move(
            .builtIn(.star), from: .side(.top), index: 0, to: .side(.left), position: 0)
        let hasMovedAGhost = garland.move(
            .builtIn(.cocoa), from: .side(.top), index: 0, to: .side(.bottom), position: 0)
        #expect(!hasMoved && !hasMovedAGhost)
        #expect(garland == before)
    }

    @Test func aGarlandSurvivesStorage() throws {
        let id = UUID()
        var garland = GarlandPreset.classic.garland
        garland.hang(.custom(id), at: .side(.top))
        let restored = try JSONDecoder().decode(Garland.self, from: JSONEncoder().encode(garland))
        #expect(restored == garland)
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

    @Test func aScreenTooSmallForACharmStaysBare() {
        let layout = GarlandLayout(
            garland: Garland(top: [.builtIn(.bell)]), size: CGSize(width: 50, height: 50), charmSize: 46)
        #expect(layout.charms.isEmpty)
    }

    @Test func aPushedCharmSwingsAndComesToRest() {
        var swing = Swing()
        swing.push(4)
        swing.advance(by: 0.1, wind: 0)
        #expect(swing.angle > 0.1)
        for _ in 0..<600 { swing.advance(by: 1.0 / 30, wind: 0) }
        #expect(abs(swing.angle) < 0.002)
    }

    @Test func aHardPushStaysWithinTheLimit() {
        var swing = Swing()
        for _ in 0..<50 {
            swing.push(100)
            swing.advance(by: 5, wind: 0)
            #expect(abs(swing.angle) <= 1.1)
        }
    }
}

@MainActor
struct GarlandStoreTests {
    private let preferences = InMemoryPreferences()
    private let pictures = FakePictures()

    private func store() -> GarlandStore { GarlandStore(preferences: preferences, pictures: pictures) }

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
    }

    @Test func aRejectedPictureLeavesNoCharm() {
        pictures.rejects = true
        let store = store()
        #expect(throws: FakePictures.NotAPicture.self) { try store.addPicture(from: URL(filePath: "/tmp/notes.txt")) }
        #expect(store.customCharms.isEmpty)
    }
}
