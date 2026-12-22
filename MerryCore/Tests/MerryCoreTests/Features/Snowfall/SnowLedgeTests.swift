import CoreGraphics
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
}
