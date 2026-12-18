import CoreGraphics
import Testing

@testable import MerryCore

struct SideFadeTests {
    private static let screen = CGSize(width: 1920, height: 1080)
    private static let size: CGFloat = 40
    private static let reach = size * SideFade.depth
    private static let middle = CGPoint(x: 960, y: 540)
    private static let sides = Garland.Side.allCases.map(Garland.Spot.side)
    private static let corners = Garland.Corner.allCases.map(Garland.Spot.corner)

    private static func advance(_ fade: inout SideFade, by seconds: Double, pointer: CGPoint?) {
        fade.advance(by: seconds, pointer: pointer, size: screen, charmSize: size)
    }

    /// A fade that held the pointer at `point` long enough to settle.
    private static func settled(at point: CGPoint?) -> SideFade {
        var fade = SideFade()
        advance(&fade, by: SideFade.transition, pointer: point)
        return fade
    }

    // MARK: Which side the pointer is over

    private static let reachCases: [(Garland.Side, CGPoint, Bool)] = [
        (.top, CGPoint(x: 960, y: reach - 1), true),
        (.top, CGPoint(x: 960, y: reach), false),
        (.top, CGPoint(x: 960, y: -1), true),
        (.bottom, CGPoint(x: 960, y: screen.height - reach + 1), true),
        (.bottom, CGPoint(x: 960, y: screen.height - reach), false),
        (.left, CGPoint(x: reach - 1, y: 540), true),
        (.left, CGPoint(x: reach, y: 540), false),
        (.right, CGPoint(x: screen.width - reach + 1, y: 540), true),
        (.right, CGPoint(x: screen.width - reach, y: 540), false),
        (.top, middle, false),
        (.bottom, middle, false),
        (.left, middle, false),
        (.right, middle, false),
    ]

    @Test(arguments: reachCases)
    func aSideReachesAsFarAsItsDepthFromItsEdge(side: Garland.Side, pointer: CGPoint, reaches: Bool) {
        #expect(SideFade.reaches(side, pointer: pointer, size: Self.screen, charmSize: Self.size) == reaches)
    }

    /// The strip of a side holds the whole body of every charm on it, so the pointer over any charm fades its side.
    @MainActor
    @Test(arguments: GarlandPreset.allCases)
    func everyCharmLiesInsideTheStripOfItsSides(preset: GarlandPreset) {
        for charmSize in [GarlandStore.sizes.lowerBound, GarlandStore.sizes.upperBound] {
            let layout = GarlandLayout(garland: preset.garland, size: Self.screen, charmSize: charmSize)
            #expect(!layout.charms.isEmpty)
            for charm in layout.charms {
                // The point of the body nearest the middle of the screen, just inside it.
                let center = charm.center(size: charmSize)
                let half = charmSize / 2 - 0.5
                let inner = CGPoint(
                    x: center.x + (center.x < Self.screen.width / 2 ? half : -half),
                    y: center.y + (center.y < Self.screen.height / 2 ? half : -half))
                let sides: [Garland.Side] =
                    switch charm.spot {
                    case .side(let side): [side]
                    case .corner(.topLeft): [.top, .left]
                    case .corner(.topRight): [.top, .right]
                    case .corner(.bottomRight): [.bottom, .right]
                    case .corner(.bottomLeft): [.bottom, .left]
                    }
                for side in sides {
                    #expect(
                        SideFade.reaches(side, pointer: inner, size: Self.screen, charmSize: charmSize),
                        "\(charm.charm) on \(charm.spot) at size \(charmSize)")
                }
            }
        }
    }

    // MARK: How the sides fade

    @Test func nothingFadesBeforeThePointerComes() {
        let fade = SideFade()
        for spot in Self.sides + Self.corners { #expect(fade.opacity(of: spot) == 1) }
    }

    @Test func thePointerInTheMiddleFadesNothing() {
        let fade = Self.settled(at: Self.middle)
        for spot in Self.sides + Self.corners { #expect(fade.opacity(of: spot) == 1) }
    }

    @Test func thePointerOverTheTopFadesTheTopAndItsCorners() {
        let fade = Self.settled(at: CGPoint(x: 960, y: 10))
        #expect(fade.opacity(of: .side(.top)) == SideFade.faded)
        #expect(fade.opacity(of: .corner(.topLeft)) == SideFade.faded)
        #expect(fade.opacity(of: .corner(.topRight)) == SideFade.faded)
        for spot in [
            Garland.Spot.side(.left), .side(.right), .side(.bottom), .corner(.bottomLeft), .corner(.bottomRight),
        ] {
            #expect(fade.opacity(of: spot) == 1)
        }
    }

    private static let cornerCases: [(CGPoint, Garland.Spot, [Garland.Spot])] = [
        (CGPoint(x: 10, y: 10), .corner(.topLeft), [.side(.top), .side(.left)]),
        (CGPoint(x: screen.width - 10, y: 10), .corner(.topRight), [.side(.top), .side(.right)]),
        (CGPoint(x: screen.width - 10, y: screen.height - 10), .corner(.bottomRight), [.side(.bottom), .side(.right)]),
        (CGPoint(x: 10, y: screen.height - 10), .corner(.bottomLeft), [.side(.bottom), .side(.left)]),
    ]

    @Test(arguments: cornerCases)
    func thePointerInACornerFadesBothOfItsSides(pointer: CGPoint, corner: Garland.Spot, faded: [Garland.Spot]) {
        let fade = Self.settled(at: pointer)
        #expect(fade.opacity(of: corner) == SideFade.faded)
        for spot in Self.sides {
            #expect(fade.opacity(of: spot) == (faded.contains(spot) ? SideFade.faded : 1))
        }
    }

    private static let sideCases: [(CGPoint, Garland.Spot, [Garland.Spot])] = [
        (CGPoint(x: 10, y: 540), .side(.left), [.corner(.topLeft), .corner(.bottomLeft)]),
        (CGPoint(x: screen.width - 10, y: 540), .side(.right), [.corner(.topRight), .corner(.bottomRight)]),
        (CGPoint(x: 960, y: screen.height - 10), .side(.bottom), [.corner(.bottomLeft), .corner(.bottomRight)]),
    ]

    @Test(arguments: sideCases)
    func eachSideFadesWithItsCorners(pointer: CGPoint, side: Garland.Spot, corners: [Garland.Spot]) {
        let fade = Self.settled(at: pointer)
        #expect(fade.opacity(of: side) == SideFade.faded)
        for corner in Self.corners {
            #expect(fade.opacity(of: corner) == (corners.contains(corner) ? SideFade.faded : 1))
        }
    }

    @Test func theFadeTakesItsTime() {
        var fade = SideFade()
        Self.advance(&fade, by: SideFade.transition / 4, pointer: CGPoint(x: 960, y: 10))
        #expect(fade.opacity(of: .side(.top)) == 0.75)
    }

    @Test func aSideStaysFadedForAMomentAfterThePointerLeaves() {
        var fade = Self.settled(at: CGPoint(x: 960, y: 10))
        Self.advance(&fade, by: SideFade.linger / 2, pointer: Self.middle)
        #expect(fade.opacity(of: .side(.top)) == SideFade.faded)
        Self.advance(&fade, by: SideFade.linger / 2, pointer: nil)
        #expect(fade.opacity(of: .side(.top)) == 1)
    }

    @Test func aSideComesBackGraduallyOnceTheMomentIsOver() {
        var fade = Self.settled(at: CGPoint(x: 960, y: 10))
        Self.advance(&fade, by: SideFade.linger - 0.01, pointer: nil)
        Self.advance(&fade, by: 0.01, pointer: nil)
        #expect(fade.opacity(of: .side(.top)) > SideFade.faded)
        #expect(fade.opacity(of: .side(.top)) < 1)
    }

    @Test func comingBackStartsTheMomentAgain() {
        var fade = Self.settled(at: CGPoint(x: 960, y: 10))
        Self.advance(&fade, by: SideFade.linger - 0.1, pointer: nil)
        Self.advance(&fade, by: 0.01, pointer: CGPoint(x: 960, y: 10))
        Self.advance(&fade, by: SideFade.linger - 0.1, pointer: nil)
        #expect(fade.opacity(of: .side(.top)) == SideFade.faded)
    }

    /// The pointer wanders around the screen, and often across the edge of the top side. Each dip of the opacity is a
    /// flash, so two must be at least half a second apart.
    @Test func aSideNeverComesAndGoesTwiceASecond() {
        let inside = CGPoint(x: 960, y: Self.reach - 1)
        let outside = CGPoint(x: 960, y: Self.reach + 1)
        let justOverTheMoment = SideFade.linger + 0.02
        forAll(
            seed: 5,
            edges: [
                Array(stride(from: 0, to: 20, by: justOverTheMoment)).map { ($0, inside) },
                Array(stride(from: 0, to: 20, by: 0.26)).enumerated().map {
                    ($1, $0.isMultiple(of: 2) ? inside : outside)
                },
                [(0, inside), (0.05, outside), (0.1, inside)],
            ]
        ) { random in
            var time = 0.0
            return (0..<random.int(1...60)).map { _ in
                time += random.pick([0.02, 0.1, 0.26, 0.5, 1, SideFade.linger, justOverTheMoment, 3])
                let point =
                    random.bool()
                    ? random.pick([inside, outside, Self.middle])
                    : CGPoint(x: random.double(0...Self.screen.width), y: random.double(-1...Self.screen.height))
                return (time, point)
            }
        } holds: { moves in
            var fade = SideFade()
            var last = 1.0
            var isFalling = false
            var dips: [Double] = []
            for frame in 0..<(60 * 40) {
                let time = Double(frame) / 60
                let pointer = moves.last { $0.0 <= time }?.1
                Self.advance(&fade, by: 1.0 / 60, pointer: pointer)
                let opacity = fade.opacity(of: .side(.top))
                if opacity < last {
                    isFalling = true
                } else if opacity > last, isFalling {
                    dips.append(time)
                    isFalling = false
                }
                last = opacity
            }
            return zip(dips, dips.dropFirst()).allSatisfy { $1 - $0 >= 0.5 }
        }
    }
}
