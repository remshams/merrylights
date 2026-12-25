import CoreGraphics
import Darwin
import Testing

@testable import MerryCore

struct SnowLedgeTests {
    private static let ledge = SnowLedge(
        window: 1, left: 100, right: 400, y: 300, bottom: 500, deepest: 13, open: [100...400])

    /// Every point of the edge near a side is as far from the middle of the arc as the corner is round.
    @Test func theEdgeOfAWindowBendsAroundItsCorners() {
        let corner = SnowLedge.windowCorner
        forAll(seed: 7, edges: [0, Double(corner)]) { random in
            random.double(0...Double(corner))
        } holds: { inset in
            let drops = [Self.ledge.drop(at: 100 + inset), Self.ledge.drop(at: 400 - inset)]
            return drops.allSatisfy { drop in
                (0...corner).contains(drop) && abs(hypot(corner - inset, corner - drop) - corner) < 0.000_001
            }
        }
    }

    @Test(arguments: [100 + SnowLedge.windowCorner, 250, 400 - SnowLedge.windowCorner])
    func theEdgeIsLevelBetweenTheCorners(x: CGFloat) {
        #expect(Self.ledge.drop(at: x) == 0)
    }

    @Test(arguments: [90.0, 100, 400, 410])
    func theEdgeIsLowestAtTheSides(x: Double) {
        #expect(Self.ledge.drop(at: x) == SnowLedge.windowCorner)
    }

    /// The steepest place that holds snow is this far from the middle of the arc, at both ends.
    @Test func snowHoldsUntilTheEdgeIsTooSteep() {
        let reach = SnowLedge.windowCorner * sin(SnowLedge.steepestAngle)
        let (left, right) = (100 + SnowLedge.windowCorner - reach, 400 - SnowLedge.windowCorner + reach)
        #expect([left + 0.01, 250, right - 0.01].allSatisfy(Self.ledge.holds))
        #expect(![100, left - 0.01, right + 0.01, 400].contains(where: Self.ledge.holds))
    }

    @Test func theGroundHoldsSnowUpToItsEnds() {
        let ground = SnowLedge.ground(size: CGSize(width: 800, height: 600))
        #expect([0, 800].allSatisfy(ground.holds))
        #expect(![-1, 801].contains(where: ground.holds))
    }

    @Test(arguments: [0.0, 3, 400, 800])
    func theGroundIsLevel(x: Double) {
        let ground = SnowLedge.ground(size: CGSize(width: 800, height: 600))
        #expect(ground.corner == 0)
        #expect(ground.drop(at: x) == 0)
    }

    // MARK: Windows on top of each other

    private static let screen = CGSize(width: 1000, height: 800)

    private static func open(_ frames: [CGRect]) -> [[ClosedRange<CGFloat>]] {
        SnowLedge.ledges(of: frames.enumerated().map { DesktopWindow(id: $0, frame: $1) }, in: screen).map(\.open)
    }

    /// The open parts of the last window's edge, found by looking at every point of the screen's width. Only works for
    /// frames in whole points.
    private static func openPoints(_ frames: [CGRect]) -> [ClosedRange<CGFloat>] {
        guard let window = frames.last else { return [] }
        let y = window.minY
        guard y > SnowLedge.topClearance, y < screen.height - SnowLedge.shortest else { return [] }
        let fronts = frames.dropLast().filter { $0.minY <= y && y < $0.maxY }
        var (found, start) = ([ClosedRange<CGFloat>](), CGFloat?.none)
        // One step past the screen ends the last part.
        for x in stride(from: 0, through: screen.width, by: 1) {
            let middle = x + 0.5
            let isOpen =
                middle < screen.width && window.minX < middle && middle < window.maxX
                && !fronts.contains { $0.minX < middle && middle < $0.maxX }
            if isOpen {
                start = start ?? x
            } else if let first = start {
                if x - first >= SnowLedge.shortest { found.append(first...x) }
                start = nil
            }
        }
        return found
    }

    /// Up to 14 windows. More would take minutes with code whose work doubles with every window, instead of failing.
    @Test func snowLiesOnEveryPartOfAnEdgeThatShows() {
        func window(_ x: ClosedRange<CGFloat>) -> CGRect {
            CGRect(x: x.lowerBound, y: 200, width: x.upperBound - x.lowerBound, height: 300)
        }
        let shortest = SnowLedge.shortest
        let edges = [
            // Nothing shows between two windows that touch, and just enough or too little between two others.
            [window(100...400), window(400...700), window(100...700)],
            [window(0...300), window(300 + shortest...800), window(100...700)],
            [window(0...300), window(299 + shortest...800), window(100...700)],
            // The windows in front end where the edge starts, and start where it ends.
            [window(0...100), window(700...800), window(100...700)],
            // One beside the screen, and one that is partly off it on both sides.
            [window(1200...1800), window(-100...1100)],
        ]
        forAll(seed: 23, edges: edges) { random in
            (0..<random.int(1...14)).map { _ in
                // Few different heights, so that most windows cover each other's edges.
                CGRect(
                    x: random.int(-300...1200), y: random.pick([100, 200, 300, random.int(0...800)]),
                    width: random.pick([Int(shortest), random.int(20...200), random.int(20...1000)]),
                    height: random.int(60...600))
            }
        } holds: { frames in
            let open = Self.open(frames)
            return frames.indices.allSatisfy { open[$0] == Self.openPoints(Array(frames[...$0])) }
        }
    }

    /// Code whose work doubles with every window needs seconds for the first stack and fails there. It never gets to the
    /// second one, which it couldn't finish. The time of the thread doesn't count what else the Mac does.
    @Test func manyWindowsInOnePlaceTakeNoTime() throws {
        let frame = CGRect(x: 100, y: 200, width: 600, height: 300)
        for count in [24, 200] {
            let start = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
            let open = Self.open(Array(repeating: frame, count: count))
            let milliseconds = Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - start) / 1_000_000
            #expect(open == [[100...700]] + Array(repeating: [], count: count - 1))
            try #require(milliseconds < 50, "\(count) windows took \(milliseconds) ms.")
        }
    }
}
