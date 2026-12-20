import CoreGraphics
import Testing

@testable import MerryCore

struct SnowDriftTests {
    private static func ledge(
        _ left: CGFloat, _ right: CGFloat, y: CGFloat = 300, deepest: CGFloat = 13, open: [ClosedRange<CGFloat>]? = nil
    ) -> SnowLedge {
        SnowLedge(window: 1, left: left, right: right, y: y, deepest: deepest, open: open ?? [left...right])
    }

    /// A drift from 100 to 400 with a small heap at 160 and a big one at 340.
    private func drift() -> SnowDrift {
        var drift = SnowDrift(ledge: Self.ledge(100, 400))
        for _ in 0..<10 { drift.settle(1, at: 160) }
        for _ in 0..<20 { drift.settle(1, at: 340) }
        return drift
    }

    @Test func snowGoesWithItsWindow() throws {
        var drift = drift()
        let heights = drift.heights
        #expect(try #require(heights.max()) > 3)
        #expect(drift.follow(Self.ledge(150, 450, y: 280)) == CGVector(dx: 50, dy: -20))
        #expect(drift.heights == heights)
        #expect(drift.ledge == Self.ledge(150, 450, y: 280))
        #expect(drift.motion.isMoving)
    }

    /// Snow lies where it lay when the user pulls one side of a window.
    @Test(arguments: [(100.0, 460.0), (100, 370), (40, 400), (130, 400)])
    func snowStaysInPlaceWhenAWindowChangesItsSize(left: Double, right: Double) throws {
        var drift = drift()
        let before = drift
        #expect(drift.follow(Self.ledge(left, right)) == .zero)
        #expect(!drift.motion.isMoving)
        #expect(drift.heights.count == Int((right - left) / 6) + 1)
        for x in [160.0, 340] {
            let height = try #require(before.height(at: x))
            #expect(height > 1)
            #expect(drift.height(at: x) == height)
        }
        if left < 100 { #expect(drift.height(at: left + 12) == 0) }
        if right > 400 { #expect(drift.height(at: right - 12) == 0) }
    }

    @Test func columnsBetweenTwoPlaces() {
        let drift = drift()
        #expect(drift.columns(from: 112, to: 130) == 2..<6)
        #expect(drift.columns(from: 130, to: 112) == 2..<6)
        #expect(drift.columns(from: -50, to: 100) == 0..<1)
        #expect(drift.columns(from: 300, to: 900) == 33..<51)
    }

    @Test func aRaisedColumnKeepsWhatIsHigher() {
        var drift = SnowDrift(ledge: Self.ledge(100, 400))
        for column in [-1, 4, 51] { drift.raise(column, to: 5) }
        drift.raise(4, to: 3)
        #expect(drift.heights.enumerated().filter { $0.element != 0 }.map(\.offset) == [4])
        #expect(drift.heights[4] == 5)
    }

    /// A spike sinks to the slope that snow keeps, but only near the swept columns.
    @Test func aSpikeSlumps() {
        var drift = SnowDrift(ledge: Self.ledge(100, 400))
        for column in [0, 10, 40] { drift.raise(column, to: 12.5) }
        drift.slump(0.5, around: 8..<9)
        #expect([0, 10, 40].map { drift.heights[$0] } == [7.5, 7.5, 12.5])
        for _ in 0..<30 { drift.slump(0.5, around: 8..<9) }
        #expect(abs(drift.heights[10] - 2.5) < 0.01)
        drift.slump(0.5, around: 45..<51)
        #expect(drift.heights[40] == 7.5)
    }

    @Test func coveredSnowStaysBelowTheOtherWindow() throws {
        var drift = drift()
        let heights = drift.heights
        _ = drift.follow(Self.ledge(100, 400, open: [100...200]))
        #expect(drift.height(at: 340) == nil)
        #expect(try #require(drift.height(at: 160)) > 1)
        #expect(drift.heights == heights)
    }

    /// The snow is drawn where the window will be, so lumps have to break off there too.
    @Test func theSurfaceRunsAheadOfAMovingWindow() {
        var drift = drift()
        #expect(drift.surface(40) == CGPoint(x: 340, y: 300 - drift.heights[40]))
        for step in 1...6 {
            _ = drift.follow(Self.ledge(100 + Double(step) * 10, 400 + Double(step) * 10, y: 300 + Double(step) * 10))
            _ = drift.motion.advance(by: 1.0 / 60)
        }
        #expect(drift.lead.dx > 5 && drift.lead.dy > 5)
        #expect(drift.surface(40) == CGPoint(x: 400 + drift.lead.dx, y: 360 - drift.heights[40] + drift.lead.dy))
    }

    @Test func whatIsTakenIsGone() {
        var drift = drift()
        let before = drift.heights
        let taken = drift.take(0.5, from: 8..<12)
        #expect(taken > 0)
        #expect(abs(taken - before[8..<12].reduce(0, +) * 0.5 * SnowDrift.columnWidth) < 0.000_1)
        #expect(
            zip(drift.heights, before).enumerated().allSatisfy { column, heights in
                heights.0 == ((8..<12).contains(column) ? heights.1 * 0.5 : heights.1)
            })
    }

    @Test func onlyThinRemainsAreCleared() {
        var drift = drift()
        let before = drift.heights
        drift.clearRemains()
        #expect(drift.heights == before.map { $0 < 2 ? 0 : $0 })
        #expect(drift.heights.contains { $0 >= 2 })
        #expect(drift.heights != before)
    }

    @Test func aLumpPilesUpHigherThanFlakes() throws {
        var drift = SnowDrift(ledge: Self.ledge(100, 400))
        for _ in 0..<400 { drift.settle(3, at: 250) }
        #expect(try #require(drift.heights.max()) <= 13)
        for _ in 0..<400 { drift.settle(3, at: 250, extra: SnowDrift.pile) }
        let piled = try #require(drift.heights.max())
        #expect(piled > 13 && piled <= 13 + SnowDrift.pile)
        // Flakes that land on the pile later don't flatten it.
        drift.settle(1, at: 250)
        #expect(try #require(drift.heights.max()) > 13)
    }

    /// A ledge as narrow as a column or wider than the screen, and snow that falls on and beside it.
    private static func snowing(_ random: inout SeededRandom) -> (
        ledge: SnowLedge, flakes: [(amount: CGFloat, x: CGFloat)]
    ) {
        let left = CGFloat(random.int(0...300))
        let ledge = ledge(left, left + CGFloat(random.int(0...900)), deepest: random.pick([13, 30]))
        let flakes = (0..<random.int(1...400)).map { _ in
            (
                amount: CGFloat(random.pick([0, random.double(0...3)])),
                x: ledge.left + CGFloat(random.double(-50...950))
            )
        }
        return (ledge, flakes)
    }

    /// Settling adds at most the flake's snow, the slide only moves it, and no column is deeper than the ledge allows.
    @Test func aDriftKeepsItsSnowWithinTheLedge() {
        let ledge = Self.ledge(100, 400)
        let heap = (ledge: ledge, flakes: Array(repeating: (amount: CGFloat(3), x: CGFloat(250)), count: 400))
        forAll(seed: 10, edges: [heap], Self.snowing) { snowing in
            var drift = SnowDrift(ledge: snowing.ledge)
            return snowing.flakes.allSatisfy { flake in
                let before = drift.heights.reduce(0, +)
                drift.settle(flake.amount, at: flake.x)
                let added = drift.heights.reduce(0, +) - before
                return added >= -0.000_001 && added <= flake.amount + 0.000_001
                    && drift.heights.allSatisfy { (0...snowing.ledge.deepest).contains($0) }
            }
        }
    }

    @Test func aDriftIsAsWideAsItsLedge() {
        let drift = SnowDrift(ledge: .ground(size: CGSize(width: 800, height: 600)))
        #expect(drift.height(at: -1) == nil)
        #expect(drift.height(at: 400) == 0)
        #expect(drift.height(at: 801) == nil)
    }
}
