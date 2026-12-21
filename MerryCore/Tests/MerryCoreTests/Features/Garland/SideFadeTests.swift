import CoreGraphics
import Testing

@testable import MerryCore

struct SideFadeTests {
    private static let screen = CGSize(width: 1920, height: 1080)
    private static let size: CGFloat = 40
    private static let reach = size * SideFade.depth
    private static let faded = GarlandStore.defaultFadedOpacity
    private static let middle = CGPoint(x: 960, y: 540)
    private static let spots =
        Garland.Side.allCases.map(Garland.Spot.side) + Garland.Corner.allCases.map(Garland.Spot.corner)

    private static func advance(_ fade: inout SideFade, by seconds: Double, pointer: CGPoint?, faded: Double = faded) {
        fade.advance(by: seconds, pointer: pointer, size: screen, charmSize: size, faded: faded)
    }

    /// A fade that held the pointer at `point` long enough to settle.
    private static func settled(at point: CGPoint?) -> SideFade {
        var fade = SideFade()
        advance(&fade, by: SideFade.transition, pointer: point)
        return fade
    }

    /// `opacity(of:)` is cheap only while nothing is left of old fades.
    @Test func aFadeThatIsOverLeavesNothingBehind() {
        var fade = Self.settled(at: CGPoint(x: 1, y: 1))
        #expect(fade != SideFade())
        Self.advance(&fade, by: SideFade.linger, pointer: Self.middle)
        Self.advance(&fade, by: SideFade.transition, pointer: Self.middle)
        #expect(fade == SideFade())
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
                    case .corner(let corner): [corner.sides.horizontal, corner.sides.vertical]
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
        for spot in Self.spots { #expect(fade.opacity(of: spot) == 1) }
    }

    @Test func thePointerInTheMiddleFadesNothing() {
        let fade = Self.settled(at: Self.middle)
        for spot in Self.spots { #expect(fade.opacity(of: spot) == 1) }
    }

    /// Where the pointer rests, and every spot that fades for it.
    private static let fadeCases: [(CGPoint, [Garland.Spot])] = [
        (CGPoint(x: 960, y: 10), [.side(.top), .corner(.topLeft), .corner(.topRight)]),
        (CGPoint(x: screen.width - 10, y: 540), [.side(.right), .corner(.topRight), .corner(.bottomRight)]),
        (CGPoint(x: 960, y: screen.height - 10), [.side(.bottom), .corner(.bottomLeft), .corner(.bottomRight)]),
        (CGPoint(x: 10, y: 540), [.side(.left), .corner(.topLeft), .corner(.bottomLeft)]),
        (
            CGPoint(x: 10, y: 10),
            [.side(.top), .side(.left), .corner(.topLeft), .corner(.topRight), .corner(.bottomLeft)]
        ),
        (
            CGPoint(x: screen.width - 10, y: 10),
            [.side(.top), .side(.right), .corner(.topLeft), .corner(.topRight), .corner(.bottomRight)]
        ),
        (
            CGPoint(x: screen.width - 10, y: screen.height - 10),
            [.side(.bottom), .side(.right), .corner(.topRight), .corner(.bottomRight), .corner(.bottomLeft)]
        ),
        (
            CGPoint(x: 10, y: screen.height - 10),
            [.side(.bottom), .side(.left), .corner(.topLeft), .corner(.bottomRight), .corner(.bottomLeft)]
        ),
    ]

    @Test(arguments: fadeCases)
    func aSideFadesWithItsCornersAndAPointerInACornerFadesBothSides(pointer: CGPoint, faded: [Garland.Spot]) {
        let fade = Self.settled(at: pointer)
        for spot in Self.spots {
            #expect(fade.opacity(of: spot) == (faded.contains(spot) ? Self.faded : 1), "\(spot)")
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
        #expect(fade.opacity(of: .side(.top)) == Self.faded)
        Self.advance(&fade, by: SideFade.linger / 2, pointer: nil)
        #expect(fade.opacity(of: .side(.top)) > Self.faded)
    }

    @Test func aSideComesBackGraduallyOnceTheMomentIsOver() {
        var fade = Self.settled(at: CGPoint(x: 960, y: 10))
        Self.advance(&fade, by: SideFade.linger - 0.01, pointer: nil)
        Self.advance(&fade, by: 0.01, pointer: nil)
        #expect(fade.opacity(of: .side(.top)) > Self.faded)
        #expect(fade.opacity(of: .side(.top)) < 1)
    }

    @Test func comingBackStartsTheMomentAgain() {
        var fade = Self.settled(at: CGPoint(x: 960, y: 10))
        Self.advance(&fade, by: SideFade.linger - 0.1, pointer: nil)
        Self.advance(&fade, by: 0.01, pointer: CGPoint(x: 960, y: 10))
        Self.advance(&fade, by: SideFade.linger - 0.1, pointer: nil)
        #expect(fade.opacity(of: .side(.top)) == Self.faded)
    }

    /// The pointer wanders around the screen, and often across the edges of the top and the left side. Each dip of the
    /// opacity of the top or the corner between them is a flash, so two must be at least
    /// `1 / Twinkle.fastestFlashesPerSecond` apart, whatever faded opacity the user chose.
    @Test(arguments: [GarlandStore.fadedOpacities.lowerBound, faded, GarlandStore.fadedOpacities.upperBound])
    func aSideOrCornerNeverComesAndGoesTwiceASecond(faded: Double) {
        let inside = CGPoint(x: 960, y: Self.reach - 1)
        let outside = CGPoint(x: 960, y: Self.reach + 1)
        let left = CGPoint(x: Self.reach - 1, y: 540)
        let justOverTheMoment = SideFade.linger + 0.02
        forAll(
            seed: 5,
            edges: [
                Array(stride(from: 0, to: 20, by: justOverTheMoment)).map { ($0, inside) },
                Array(stride(from: 0, to: 20, by: 0.26)).enumerated().map {
                    ($1, $0.isMultiple(of: 2) ? inside : outside)
                },
                [(0, inside), (0.05, outside), (0.1, inside)],
                // The top starts to come back just after the pointer touched the left side, which is still fading. The
                // corner between them must not follow one side back and the other down again.
                [
                    (0, inside), (1, Self.middle), (1 + SideFade.linger - 0.24, left),
                    (1 + SideFade.linger - 0.22, Self.middle),
                ],
            ]
        ) { random in
            var time = 0.0
            return (0..<random.int(1...60)).map { _ in
                time += random.pick([0.02, 0.1, 0.26, 0.5, 1, SideFade.linger, justOverTheMoment, 3])
                let point =
                    random.bool()
                    ? random.pick([inside, outside, left, Self.middle])
                    : CGPoint(x: random.double(0...Self.screen.width), y: random.double(-1...Self.screen.height))
                return (time, point)
            }
        } holds: { moves in
            // A corner fades on its own clock, so it gets a check of its own.
            let spots: [Garland.Spot] = [.side(.top), .corner(.topLeft)]
            var fade = SideFade()
            var last = spots.map { _ in 1.0 }
            var isFalling = spots.map { _ in false }
            var dips: [[Double]] = spots.map { _ in [] }
            for frame in 0..<(60 * 40) {
                let time = Double(frame) / 60
                let pointer = moves.last { $0.0 <= time }?.1
                Self.advance(&fade, by: 1.0 / 60, pointer: pointer, faded: faded)
                for (index, spot) in spots.enumerated() {
                    let opacity = fade.opacity(of: spot)
                    if opacity < last[index] {
                        isFalling[index] = true
                    } else if opacity > last[index], isFalling[index] {
                        dips[index].append(time)
                        isFalling[index] = false
                    }
                    last[index] = opacity
                }
            }
            return dips.allSatisfy { times in
                zip(times, times.dropFirst()).allSatisfy { $1 - $0 >= 1 / Twinkle.fastestFlashesPerSecond }
            }
        }
    }
}
