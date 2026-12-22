import CoreGraphics
import Testing

@testable import MerryCore

struct SnowDriftTests {
    private static func ledge(
        _ left: CGFloat, _ right: CGFloat, y: CGFloat = 300, bottom: CGFloat = 500, deepest: CGFloat = 13,
        open: [ClosedRange<CGFloat>]? = nil
    ) -> SnowLedge {
        SnowLedge(
            window: 1, left: left, right: right, y: y, bottom: bottom, deepest: deepest, open: open ?? [left...right])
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

    /// The user pulls a corner, so the snow stays in place there too.
    @Test(arguments: [
        ledge(100, 370, bottom: 440), ledge(130, 400, bottom: 440), ledge(100, 370, y: 260), ledge(130, 400, y: 260),
    ])
    func snowStaysInPlaceWhenTheUserPullsACorner(new: SnowLedge) throws {
        var drift = drift()
        let before = drift
        _ = drift.follow(new)
        for x in [160.0, 340] { #expect(try #require(drift.height(at: x)) == before.height(at: x)) }
    }

    /// The snow at the new end was in the middle before. Deep snow there would stick out past the side of the window.
    @Test(arguments: [(100.0, 250.0), (250, 400)])
    func snowThinsOutTowardTheEndsOfANarrowerWindow(left: Double, right: Double) throws {
        var drift = SnowDrift(ledge: Self.ledge(100, 400))
        for _ in 0..<40 { drift.pile(1) }
        let slope = Array(drift.heights.prefix(6))
        #expect(slope == slope.sorted() && slope[0] < 2 && slope[5] > 10)
        _ = drift.follow(Self.ledge(left, right))
        #expect(Array(drift.heights.prefix(6)) == slope)
        #expect(Array(drift.heights.reversed().prefix(6)) == slope)
        #expect(try #require(drift.height(at: (left + right) / 2)) == 13)
    }

    /// Mission Control draws each window smaller at another place and puts it back afterwards. The long list is
    /// measured. In the others, a side or an edge of the small window lies where it lay before.
    @Test(arguments: [
        [ledge(16, 246, y: 366, bottom: 542)],
        [ledge(300, 530, y: 366, bottom: 542)],
        [ledge(570, 800, y: 366, bottom: 542)],
        [ledge(16, 246, y: 398, bottom: 574)],
        [ledge(16, 246, y: 604, bottom: 780)],
        [
            (281, 764, 395, 765), (242, 687, 391, 732), (158, 524, 382, 661), (97, 404, 375, 610), (60, 331, 371, 578),
            (39, 290, 369, 561), (28, 268, 367, 551), (22, 257, 367, 546), (18, 250, 366, 543), (17, 248, 366, 543),
            (17, 247, 366, 542), (16, 246, 366, 542), (35, 283, 368, 558), (118, 444, 377, 627), (192, 589, 386, 690),
            (240, 684, 391, 730), (268, 740, 394, 754), (284, 769, 396, 767), (292, 785, 397, 774),
            (296, 793, 397, 776), (298, 797, 397, 778), (299, 799, 397, 780),
        ].map { ledge($0, $1, y: $2, bottom: $3) },
    ])
    func snowCoversAWindowThatMissionControlShrankAndPutBack(steps: [SnowLedge]) throws {
        var drift = SnowDrift(ledge: Self.ledge(300, 800, y: 398, bottom: 780))
        for x in stride(from: 330.0, to: 780, by: 6) { drift.settle(5, at: x) }
        for _ in 0..<10 { drift.settle(3, at: 700) }
        let before = drift
        #expect(try #require(before.height(at: 700)) > 2 * #require(before.height(at: 400)))
        for step in steps { _ = drift.follow(step) }
        _ = drift.follow(before.ledge)
        for x in stride(from: 330.0, to: 780, by: 30) {
            #expect(abs(try #require(drift.height(at: x)) - #require(before.height(at: x))) < 2.5)
        }
    }

    /// The snow on a small window is steep at the ends, because the slopes shrank with it. The window stands still for a
    /// while, or its last step keeps a corner in place, as when a user makes it a little narrower.
    @Test(arguments: [(250.0, 250.0), (250, 249), (249, 249)])
    func snowKeepsItsSlopesWhileMissionControlShowsTheWindow(first: Double, last: Double) {
        var drift = SnowDrift(ledge: Self.ledge(300, 800, y: 398, bottom: 780))
        for _ in 0..<40 { drift.pile(1) }
        let before = drift
        _ = drift.follow(Self.ledge(16, first, y: 366, bottom: 542))
        for _ in 0..<3 { _ = drift.follow(Self.ledge(16, last, y: 366, bottom: 542)) }
        _ = drift.follow(before.ledge)
        #expect(zip(drift.heights, before.heights).allSatisfy { abs($0 - $1) < 2 })
    }

    /// A heap at three quarters of the wide window lies at three quarters of the narrow one.
    @Test func snowKeepsItsPlaceOnAWindowThatShrinks() throws {
        var drift = SnowDrift(ledge: Self.ledge(100, 700))
        for _ in 0..<20 { drift.settle(1, at: 550) }
        let highest = try #require(drift.heights.max())
        _ = drift.follow(Self.ledge(200, 400, y: 350, bottom: 420))
        #expect(try #require(drift.height(at: 350)) > highest * 0.6)
        #expect(drift.height(at: 250) == 0)
    }

    /// Snow that changes its width covers the new ledge and gets neither higher nor lower than it was anywhere.
    @Test func stretchedSnowStaysBetweenItsHeights() {
        let narrow = (from: CGFloat(300), to: CGFloat(0), flakes: [CGFloat(10), 200])
        let wide = (from: CGFloat(0), to: CGFloat(300), flakes: [CGFloat(3)])
        forAll(seed: 12, edges: [narrow, wide]) { random in
            (
                from: CGFloat(random.int(0...900)), to: CGFloat(random.int(0...900)),
                flakes: (0..<random.int(1...60)).map { _ in CGFloat(random.double(0...900)) }
            )
        } holds: { resize in
            var drift = SnowDrift(ledge: Self.ledge(100, 100 + resize.from))
            for x in resize.flakes { drift.settle(2, at: 100 + x) }
            let (lowest, highest) = (drift.heights.min() ?? 0, drift.heights.max() ?? 0)
            _ = drift.follow(Self.ledge(50, 50 + resize.to, y: 350, bottom: 420))
            return drift.heights.count == SnowDrift(ledge: drift.ledge).heights.count
                && drift.heights.allSatisfy { $0 >= lowest - 0.000_001 && $0 <= highest + 0.000_001 }
        }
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

    /// A drift with a pile as high as snow gets.
    private func fullDrift() -> SnowDrift {
        var drift = drift()
        for _ in 0..<200 { drift.settle(5, at: 250, extra: SnowDrift.pile) }
        return drift
    }

    /// `reached` skips what is above the highest snow without a look at the heights. It must not miss anything there.
    @Test func whatComesDownToTheSnowReachesIt() throws {
        let drift = fullDrift()
        let y = drift.ledge.y
        let highest = drift.ledge.deepest + SnowDrift.pile
        #expect(try #require(drift.heights.max()) == highest)
        let low = drift.ledge.drop(at: 103)
        #expect(low > 5)
        let edges: [(x: Double, start: Double, end: Double)] = [
            // The top of the pile, and just above it.
            (250, y - 50, y - highest), (250, y - 50, y - highest - 0.01),
            // As far below the ledge as something may start, and just before that.
            (250, y + SnowDrift.catches, y + 9), (250, y + SnowDrift.catches - 0.01, y + 9),
            // Beside the ledge.
            (99, y - 5, y + 5), (401, y - 5, y + 5),
            // Down at the side of the window, where the edge is too steep.
            (100, y + 5, y + 30), (400, y + 5, y + 30),
            // On the round corner, and just before the snow there.
            (103, y - 5, y + low), (103, y - 5, y + low - drift.heights[0] - 0.01),
            // As far below the round corner as something may start, and just before that.
            (103, y + low + SnowDrift.catches, y + 30), (103, y + low + SnowDrift.catches - 0.01, y + 30),
        ]
        forAll(seed: 41, count: 2000, edges: edges) { random in
            let start = random.double((y - 60)...(y + 20))
            return (x: random.double(90...410), start: start, end: start + random.double(0...30))
        } holds: { fall in
            let edge = y + drift.ledge.drop(at: fall.x)
            let expected = drift.height(at: fall.x).flatMap { height in
                let isThere = fall.end >= edge - height && fall.start < edge + SnowDrift.catches
                return isThere && drift.ledge.holds(fall.x) ? edge - height : nil
            }
            return drift.reached(at: fall.x, from: fall.start, to: fall.end) == expected
        }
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

    /// Lumps break off where the snow on a round corner shows, not above it.
    @Test func theSurfaceBendsDownAtTheCorners() {
        let drift = SnowDrift(ledge: Self.ledge(100, 400))
        #expect(drift.surface(0) == CGPoint(x: 100, y: 300 + SnowLedge.windowCorner))
        #expect(drift.surface(3) == CGPoint(x: 118, y: 300))
        #expect(drift.surface(50) == CGPoint(x: 400, y: 300 + SnowLedge.windowCorner))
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
