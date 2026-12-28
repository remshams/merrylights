import CoreGraphics
import MerryCore
import SwiftUI
import Testing

@testable import Merrylights

@MainActor
struct LongFuseTests {
    private nonisolated static let sizes = [
        CGSize(width: 1000, height: 560), CGSize(width: 1600, height: 900), CGSize(width: 900, height: 1600),
        CGSize(width: 5120, height: 1440),
    ]
    private nonisolated static let garlands: [Garland?] = [
        nil, Garland(top: [.builtIn(.standardBulb)]), Garland(bottom: [.builtIn(.snowman)]),
        GarlandPreset.midnight.garland, GarlandPreset.warmWhite.garland,
    ]

    private func set(_ size: CGSize, _ garland: Garland?, seed: Int = 0, time: Double = 0) -> StageSet {
        StageSet(
            size: size, time: time, surprise: .longFuse, seed: seed,
            garland: garland.map { GarlandLayout(garland: $0, size: size, charmSize: 46) }, fortune: .snail)
    }

    /// Every garland and every screen has a fuse in one piece that nobody has to look for outside the screen.
    @Test(arguments: sizes, garlands)
    func theFuseRunsAroundTheScreenInOnePiece(size: CGSize, garland: Garland?) {
        for seed in [0, 1] {
            let route = LongFuseShow.route(set(size, garland, seed: seed))
            let places = stride(from: 0, through: route.length, by: 2).map(route.point)
            let screen = CGRect(origin: .zero, size: size)
            #expect(places.allSatisfy(screen.contains))
            #expect(zip(places, places.dropFirst()).allSatisfy { hypot($0.x - $1.x, $0.y - $1.y) < 5 })
            for edge in [screen.minX, screen.maxX] {
                #expect(places.contains { abs($0.x - edge) < 30 && abs($0.y - size.height / 2) < 20 })
            }
            #expect(places.contains { $0.y < 40 && abs($0.x - size.width / 2) < 20 })
        }
    }

    /// The cable hangs in swags, and the fuse is wound around it, also in a mirrored show.
    @Test(arguments: [0, 1]) func theFuseFollowsTheCableOnTop(seed: Int) throws {
        let set = set(Self.sizes[1], GarlandPreset.midnight.garland, seed: seed)
        let route = LongFuseShow.route(set)
        let top = stride(from: 0, through: route.length, by: 5).map(route.point)
            .filter { $0.y < 40 && (100..<1500).contains($0.x) }
        try #require(!top.isEmpty)
        for place in top {
            let cable = try #require(set.garland?.topWireY(at: set.x(place.x)))
            #expect(abs(place.y - cable) < 8, "at \(place)")
        }
    }

    /// The garland is dark when the fuse burns, and each charm lights up when the spark is there, not before.
    @Test(arguments: [0, 1]) func theSparkLightsTheCharmsOnItsWay(seed: Int) throws {
        let garland = GarlandPreset.midnight.garland
        let layout = try #require(set(Self.sizes[1], garland).garland)
        var lit: Set<Int> = []
        var farthest: CGFloat = 0
        for time in stride(from: LongFuseShow.burns, to: LongFuseShow.isBurnt, by: 1 / 30) {
            let set = set(Self.sizes[1], garland, seed: seed, time: time)
            let spark = try #require(LongFuseShow.spark(at: time, LongFuseShow.route(set)))
            let effects = LongFuseShow.effects(set)
            for charm in layout.charms where effects.power(of: charm) > 0.05 && lit.insert(charm.order).inserted {
                let center = charm.center(size: layout.charmSize)
                // The charms between the loose end and the box have no fuse beside them.
                guard abs(center.x - set.size.width / 2) > 260 || center.y < set.size.height / 2 else { continue }
                farthest = max(farthest, hypot(set.x(center.x) - spark.x, center.y - spark.y))
            }
        }
        #expect(farthest < 190, "The spark was \(farthest) points away")
        #expect(lit.count > layout.charms.count * 9 / 10)
        let after = LongFuseShow.effects(set(Self.sizes[1], garland, seed: seed, time: LongFuseShow.isGone))
        #expect(layout.charms.allSatisfy { after.power(of: $0) == 1 })
    }

    /// The fountains, the wheel on its post and the wheel that rolls around the screen (ADR 0005).
    /// They fly farther on a tall screen.
    @Test(arguments: [CGSize(width: 1600, height: 900), CGSize(width: 1600, height: 2400)], [0, 1])
    func theFountainsAndTheWheelFlashAtMostTwiceASecond(size: CGSize, seed: Int) throws {
        let flashes = try #require(
            SkyFlashes(duration: Surprise.longFuse.duration, size: size) { time in
                var sky = SpriteBatch()
                LongFuseShow.addSky(set(size, nil, seed: seed, time: time), to: &sky)
                return sky
            })
        #expect(flashes.inWholeSky <= 2)
        #expect(flashes.inOnePart <= 2)
    }

    /// The stripes start at the box. If they started at the end that burns, they would slide along the whole fuse and
    /// flicker, in parts that are too small for the count of flashes (ADR 0005).
    @Test func theStripesLieStillWhileTheFuseBurns() {
        let route = LongFuseShow.route(set(Self.sizes[1], nil))
        func places(from: CGFloat) -> [CGPoint] {
            var places: [CGPoint] = []
            route.path(from: from, to: route.length).forEach { element in
                switch element {
                case .move(let place), .line(let place): places.append(place)
                default: break
                }
            }
            return places
        }
        let (whole, half) = (places(from: 0), places(from: route.length / 2 + 3))
        #expect(half.count > 100)
        // The last place is the end that burns.
        #expect(whole.starts(with: half.dropLast()))
    }

    /// The wheel while it spins up on its post, where the same places see it turn again and again (ADR 0005). Afterwards
    /// it rolls past each place once.
    @Test(arguments: [CGSize(width: 1000, height: 560), CGSize(width: 1600, height: 900)])
    func theWheelOnItsPostFlashesAtMostTwiceASecond(size: CGSize) throws {
        let start = LongFuseShow.boards
        // A tube is too small for the count below.
        for time in stride(from: start, to: LongFuseShow.drops, by: 0.1) {
            func turn(at time: Double) -> Double {
                LongFuseShow.wheel(at: min(time, LongFuseShow.drops), set(size, nil)).rotation / (2 * .pi)
            }
            #expect((turn(at: time + 1) - turn(at: time)) * Double(FuseCrate.tubes) <= 2)
        }
        let flashes = try #require(
            SkyFlashes(duration: LongFuseShow.drops - start, size: size) { time, scale in
                Canvas { context, _ in LongFuseShow.wheel(set(size, nil, time: start + time), context) {} }
                    .cgImage(size: size, scale: scale)
            })
        #expect(flashes.inWholeSky <= 2)
        #expect(flashes.inOnePart <= 2)
    }

    /// The spokes are too thin for the count of flashes, so a fast wheel must not show how far it has turned (ADR 0005).
    @Test func theSpokesOfAFastWheelRunTogether() throws {
        func pixels(rotation: Double) throws -> [UInt8] {
            let size = CGSize(width: 2 * FuseCrate.wheelRadius, height: 2 * FuseCrate.wheelRadius)
            let image = Canvas { context, _ in
                var wheel = context
                wheel.translateBy(x: size.width / 2, y: size.height / 2)
                FuseCrate.drawWheelBack(rotation: rotation, blur: 1, in: wheel)
            }.cgImage(size: size, scale: 1)
            return Array(try #require(image?.dataProvider?.data) as Data)
        }
        let (still, turned) = (try pixels(rotation: 0), try pixels(rotation: 0.5))
        let difference = zip(still, turned).map { abs(Int($0) - Int($1)) }.max()
        // Out of 255. The smooth edge of the hub differs a little, and spokes that still show differ far more.
        #expect(try #require(difference) < 40)
    }

    /// The spark on its way, with all that flies off it, and one that stays where it is (ADR 0005).
    @Test(arguments: [true, false]) func aSparkFlashesAtMostTwiceASecond(moves: Bool) throws {
        let size = Self.sizes[1]
        let route = LongFuseShow.route(set(size, nil))
        let flashes = try #require(
            SkyFlashes(duration: 12, size: size) { time, scale in
                Canvas { context, _ in
                    let set = set(size, nil, time: time)
                    LongFuseShow.burningEnd(set, context) { time in
                        moves ? LongFuseShow.spark(at: time, route) : CGPoint(x: 800, y: 450)
                    }
                }.cgImage(size: size, scale: scale)
            })
        #expect(flashes.inWholeSky <= 2)
        #expect(flashes.inOnePart <= 2)
    }
}
