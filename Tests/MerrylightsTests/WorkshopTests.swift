import CoreGraphics
import Foundation
import MerryCore
import Testing

@testable import Merrylights

struct WorkshopTests {
    nonisolated private static let spots: [Garland.Spot] =
        Garland.Side.allCases.map { .side($0) } + Garland.Corner.allCases.map { .corner($0) }

    /// A drag carries text. A drag that doesn't come back as itself drops nothing, or the wrong charm.
    @Test(arguments: spots)
    func aDragComesBackAsItself(spot: Garland.Spot) {
        for charm in CharmKind.allCases.map(Charm.builtIn) + [.custom(UUID())] {
            for drag in [WorkshopDrag.charm(charm), .hung(charm, spot: spot, index: 3)] {
                #expect(WorkshopDrag(text: drag.text)?.text == drag.text)
            }
        }
    }

    @Test(arguments: ["", "nothing", "standardBulb|top", "standardBulb|middle|1", "standardBulb|top|first"])
    func textThatIsNoDragIsNone(text: String) {
        #expect(WorkshopDrag(text: text) == nil)
    }

    /// A box of 300 points that holds four charms in its middle.
    private func gap(at offset: CGFloat, isHorizontal: Bool = true) -> Int {
        let size = CGSize(width: 300, height: 300)
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let location =
            isHorizontal
            ? CGPoint(x: center.x + offset, y: center.y) : CGPoint(x: center.x, y: center.y + offset)
        return SpotBox.gap(at: location, in: size, isHorizontal: isHorizontal, count: 4)
    }

    @Test func aDropInTheMiddleGoesBetweenTheMiddleCharms() {
        #expect(gap(at: 0) == 2)
        #expect(gap(at: 0, isHorizontal: false) == 2)
    }

    @Test func aDropOneCharmFurtherGoesOneGapFurther() {
        #expect(gap(at: SpotBox.pitch) == 3)
        #expect(gap(at: -SpotBox.pitch) == 1)
        #expect(gap(at: SpotBox.pitch, isHorizontal: false) == 3)
    }

    @Test func aDropPastTheEndsGoesPastThem() {
        #expect(gap(at: -3 * SpotBox.pitch) <= 0)
        #expect(gap(at: 3 * SpotBox.pitch) >= 4)
    }
}
