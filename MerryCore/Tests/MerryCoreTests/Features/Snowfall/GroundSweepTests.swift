import CoreGraphics
import Foundation
import Testing

@testable import MerryCore

/// The pointer clears the snow on the ground.
struct GroundSweepTests {
    private static let screen = CGSize(width: 1200, height: 600)
    private static let frame = 1.0 / 60
    /// Nothing new falls, so whatever flies came off the ground.
    private static let clear = Weather(amount: 0)

    /// Deep snow on the ground and nothing in the air.
    private static let snowedIn: Snowfall = {
        var snow = Snowfall(size: screen, seed: 5)
        for _ in 0..<(400 * 20) { snow.advance(by: 1.0 / 20, weather: Weather(amount: 1)) }
        for _ in 0..<(40 * 20) { snow.advance(by: 1.0 / 20, weather: clear) }
        return snow
    }()

    private func heights(_ snow: Snowfall, _ stretch: ClosedRange<CGFloat>) -> [CGFloat] {
        snow.drifts[0].heights.enumerated().filter { stretch.contains(CGFloat($0.offset) * 6) }.map(\.element)
    }

    private func amount(_ snow: Snowfall, _ stretch: ClosedRange<CGFloat> = 0...1200) -> CGFloat {
        heights(snow, stretch).reduce(0, +)
    }

    private func count(_ kind: SnowCrumb.Kind, in snow: Snowfall) -> Int { snow.crumbs.count { $0.kind == kind } }

    /// Moves the pointer in a straight line at an even speed, in points per second.
    private func move(
        _ snow: inout Snowfall, from start: CGPoint, to end: CGPoint, speed: Double, calm: Bool = false,
        watch: (Snowfall) -> Void = { _ in }
    ) {
        let steps = max(1, Int(hypot(end.x - start.x, end.y - start.y) / speed / Self.frame))
        for step in 0...steps {
            let part = CGFloat(step) / CGFloat(steps)
            let pointer = CGPoint(x: start.x + (end.x - start.x) * part, y: start.y + (end.y - start.y) * part)
            snow.advance(by: Self.frame, weather: Weather(amount: 0, pointer: pointer, isCalm: calm))
            watch(snow)
        }
    }

    private func rest(_ snow: inout Snowfall, seconds: Double, watch: (Snowfall) -> Void = { _ in }) {
        for _ in 0..<Int(seconds * 60) {
            snow.advance(by: Self.frame, weather: Self.clear)
            watch(snow)
        }
    }

    @Test func theTestsStartWithDeepSnowAndAClearSky() {
        let snow = Self.snowedIn
        #expect(heights(snow, 100...1100).allSatisfy { $0 > 8 })
        #expect(snow.flakes.isEmpty && snow.crumbs.isEmpty && !snow.isSwept && !snow.isStormy)
        #expect(snow.shownDrifts == snow.drifts)
    }

    // MARK: Strokes

    /// Over the ground and over the Dock, to both sides.
    @Test(arguments: [(590.0, false), (640, false), (530, true), (640, true)])
    func aFastStrokeClearsTheGround(y: Double, isToTheLeft: Bool) {
        var snow = Self.snowedIn
        let (start, end) = (CGPoint(x: 40, y: y), CGPoint(x: 1160, y: y))
        var lumps = 0
        move(&snow, from: isToTheLeft ? end : start, to: isToTheLeft ? start : end, speed: 2200) {
            lumps = max(lumps, count(.lump, in: $0))
        }
        #expect(lumps > 5)
        rest(&snow, seconds: 2)
        #expect(amount(snow) < 1)
        #expect(!snow.isSwept)
    }

    @Test func otherMovementsLeaveTheSnowAlone() {
        let movements: [(CGPoint, CGPoint, Double)] = [
            // Too slow, too high up, steep, upward, and a slow way down to the Dock.
            (CGPoint(x: 40, y: 590), CGPoint(x: 1160, y: 590), GroundSweep.slowestStroke * 0.9),
            (CGPoint(x: 40, y: 500), CGPoint(x: 1160, y: 500), 4000),
            (CGPoint(x: 100, y: 100), CGPoint(x: 300, y: 570), 3000),
            (CGPoint(x: 600, y: 640), CGPoint(x: 600, y: 100), 3000),
            (CGPoint(x: 600, y: 100), CGPoint(x: 600, y: 640), GroundSweep.slowestDive * 0.9),
        ]
        for (start, end, speed) in movements {
            var snow = Self.snowedIn
            move(&snow, from: start, to: end, speed: speed) { #expect(!$0.isSwept) }
            #expect(snow.crumbs.isEmpty)
            #expect(amount(snow) > amount(Self.snowedIn) * 0.98)
        }
    }

    /// After a break, or on its way back from another screen, the pointer is somewhere else at once.
    @Test func aPointerThatWasOutOfSightDoesNotSweep() {
        var snow = Self.snowedIn
        let places: [(CGPoint?, Double)] = [
            (CGPoint(x: 100, y: 590), Self.frame), (CGPoint(x: 900, y: 590), 0.2), (nil, Self.frame),
            (CGPoint(x: 100, y: 590), Self.frame), (CGPoint(x: 1100, y: 590), 0),
            // Two frames right after each other.
            (CGPoint(x: 1112, y: 590), 0.002), (CGPoint(x: 1112, y: 575), 0.1), (CGPoint(x: 1112, y: 585), 0.002),
        ]
        for (pointer, seconds) in places {
            snow.advance(by: seconds, weather: Weather(amount: 0, pointer: pointer))
            #expect(!snow.isSwept)
        }
        #expect(snow.crumbs.isEmpty)
    }

    @Test func aFewFlakesAreNotWorthASweep() {
        var snow = Snowfall(size: Self.screen, seed: 5)
        for _ in 0..<(30 * 20) { snow.advance(by: 1.0 / 20, weather: Weather(amount: 0.1)) }
        #expect(!snow.drifts[0].isEmpty)
        move(&snow, from: CGPoint(x: 40, y: 590), to: CGPoint(x: 1160, y: 590), speed: 2500) { #expect(!$0.isSwept) }
        move(&snow, from: CGPoint(x: 600, y: 300), to: CGPoint(x: 600, y: 640), speed: 2500) { #expect(!$0.isSwept) }
    }

    // MARK: The wave

    @Test func thePointerPushesARidge() throws {
        var snow = Self.snowedIn
        move(&snow, from: CGPoint(x: 300, y: 590), to: CGPoint(x: 700, y: 590), speed: 2200)
        let ridge = try #require(snow.shownDrifts[0].heights.max())
        let deepest = try #require(snow.drifts[0].heights.max())
        #expect(ridge > deepest + 8)
        // Behind the ridge the ground is bare, and what is far ahead still lies there.
        #expect(amount(snow, 350...600) == 0)
        #expect(amount(snow, 900...1100) > amount(Self.snowedIn, 900...1100) * 0.98)
        #expect(amount(snow, 0...200) > amount(Self.snowedIn, 0...200) * 0.98)
    }

    /// The ridge has a gentle front and a steep back.
    @Test(arguments: [(300.0, 700.0), (900, 500)])
    func theRidgeLeansForward(start: Double, end: Double) throws {
        var ground = SnowDrift(ledge: .ground(size: Self.screen))
        var loose = LooseSnow(seed: 1)
        for x in stride(from: 0.0, to: 1200, by: 6) { for _ in 0..<10 { ground.settle(2, at: x) } }
        var wave = SnowWave(x: start, speed: end - start)
        _ = wave.gather(to: end, from: &ground, into: &loose)
        var bare = SnowDrift(ledge: ground.ledge)
        wave.raise(&bare)
        let crest = try #require(bare.heights.max())
        let top = try #require(bare.heights.firstIndex(of: crest))
        let first = try #require(bare.heights.firstIndex { $0 > 0 })
        let last = try #require(bare.heights.lastIndex { $0 > 0 })
        #expect(end > start ? last - top > top - first : top - first > last - top)
        #expect((first...last).contains(Int(end) / 6))
    }

    /// A short flick clears more than the pointer passed.
    @Test func theWaveRollsOnWhenThePointerStops() {
        var snow = Self.snowedIn
        move(&snow, from: CGPoint(x: 160, y: 590), to: CGPoint(x: 300, y: 590), speed: 1900)
        #expect(amount(snow, 600...1100) > amount(Self.snowedIn, 600...1100) * 0.98)
        rest(&snow, seconds: 3)
        #expect(amount(snow, 0...600) < 1)
        // It doesn't get to the other side.
        #expect(amount(snow, 1130...1190) > amount(Self.snowedIn, 1130...1190) * 0.95)
        #expect(snow.shownDrifts == snow.drifts)
        #expect(!snow.isSwept)
    }

    /// The pointer catches up with its own wave instead of starting another.
    @Test func oneStrokePushesOneWave() {
        var sweep = GroundSweep()
        var ground = Self.snowedIn.drifts[0]
        var loose = LooseSnow(seed: 1)
        var x = 100.0
        // Fast, then barely fast enough, then fast again.
        for speed in Array(repeating: 2400.0, count: 8) + Array(repeating: 1900, count: 8)
            + Array(repeating: 2600, count: 8)
        {
            x += speed * Self.frame
            sweep.advance(
                by: Self.frame, pointer: CGPoint(x: x, y: 590), isCalm: false, over: &ground, into: &loose)
            #expect(sweep.waves.count <= 1)
            if let wave = sweep.waves.first { #expect(wave.x >= x - 1) }
        }
        #expect(sweep.waves.count == 1)
        // A stroke back pushes a wave of its own.
        for place in [200.0, 160] {
            sweep.advance(
                by: Self.frame, pointer: CGPoint(x: place, y: 590), isCalm: false, over: &ground, into: &loose)
        }
        #expect(sweep.waves.contains { $0.side < 0 })
    }

    @Test func anotherStrokeFarAwayStartsAnotherWave() {
        var sweep = GroundSweep()
        var ground = Self.snowedIn.drifts[0]
        var loose = LooseSnow(seed: 1)
        for x in [700.0, 740] + [nil, 250, 290] {
            sweep.advance(
                by: Self.frame, pointer: x.map { CGPoint(x: $0, y: 590) }, isCalm: false, over: &ground, into: &loose)
        }
        #expect(sweep.waves.count == 2)
        #expect(sweep.waves.allSatisfy { $0.side > 0 })
    }

    /// Nothing flies past the side of the screen. The wave breaks there and splashes back.
    @Test(arguments: [true, false])
    func theWaveBreaksAtTheSideOfTheScreen(isToTheLeft: Bool) {
        var snow = Self.snowedIn
        move(
            &snow, from: CGPoint(x: isToTheLeft ? 700 : 500, y: 590), to: CGPoint(x: isToTheLeft ? 20 : 1180, y: 590),
            speed: 3000)
        var back = 0
        rest(&snow, seconds: 0.5) { snow in
            back = max(
                back,
                snow.crumbs.count {
                    $0.kind == .lump && (isToTheLeft ? $0.velocity.dx > 1 : $0.velocity.dx < -1) && $0.velocity.dy < 0
                        && (isToTheLeft ? $0.position.x < 250 : $0.position.x > 950)
                })
        }
        #expect(back > 3)
        rest(&snow, seconds: 1)
        #expect(amount(snow, isToTheLeft ? 0...600 : 600...1200) < 1)
    }

    /// In the middle of the screen, what is left of the wave flies on.
    @Test func aTiredWaveBreaksForward() {
        var ground = Self.snowedIn.drifts[0]
        var loose = LooseSnow(seed: 1)
        var wave = SnowWave(x: 300, speed: 200)
        _ = wave.gather(to: 600, from: &ground, into: &loose)
        wave.spray(for: Self.frame, over: ground, into: &loose)
        #expect(wave.isOver)
        #expect(!loose.crumbs.isEmpty)
        #expect(loose.crumbs.filter { $0.kind != .mist }.allSatisfy { $0.velocity.dx >= 60 && $0.velocity.dy <= -90 })
        #expect(loose.crumbs.allSatisfy { (600...700).contains($0.position.x) })
    }

    /// All the snow that a wave carries ends up in the air.
    @Test func aWaveLosesSnowWhileItRolls() {
        var ground = Self.snowedIn.drifts[0]
        var loose = LooseSnow(seed: 1)
        var wave = SnowWave(x: 300, speed: 2000)
        _ = wave.gather(to: 600, from: &ground, into: &loose)
        let load = wave.load
        wave.spray(for: Self.frame, over: ground, into: &loose)
        #expect(!wave.isOver)
        #expect(wave.load < load && wave.load > load * 0.5)
        #expect(loose.crumbs.contains { $0.kind == .lump })
        #expect(loose.crumbs.filter { $0.kind != .mist }.allSatisfy { $0.velocity.dx > 0 && $0.velocity.dy < 0 })
    }

    // MARK: The splash

    @Test func aDiveSplashesToBothSides() {
        var snow = Self.snowedIn
        var sides = Set<Bool>()
        move(&snow, from: CGPoint(x: 600, y: 300), to: CGPoint(x: 600, y: 650), speed: 2500)
        rest(&snow, seconds: 0.2) { snow in
            #expect(snow.isSwept)
            for crumb in snow.crumbs where crumb.kind == .lump {
                sides.insert(crumb.position.x > 600)
                #expect((crumb.velocity.dx > 0) == (crumb.position.x > 600))
            }
        }
        #expect(sides.count == 2)
        rest(&snow, seconds: 3)
        #expect(amount(snow, 300...900) < 5)
        #expect(!snow.isSwept && !snow.isStormy)
    }

    @Test func aFasterDiveClearsMore() {
        func left(after speed: Double) -> CGFloat {
            var snow = Self.snowedIn
            move(&snow, from: CGPoint(x: 600, y: 300), to: CGPoint(x: 600, y: 640), speed: speed)
            rest(&snow, seconds: 3)
            return amount(snow)
        }
        let (slow, fast) = (left(after: GroundSweep.slowestDive * 1.1), left(after: 3600))
        #expect(slow > 300)
        #expect(fast < slow * 0.6)
    }

    // MARK: Afterwards

    /// What lies beside the cleared ground ends in a slope.
    @Test func noCliffStaysBehind() {
        var snow = Self.snowedIn
        move(&snow, from: CGPoint(x: 400, y: 590), to: CGPoint(x: 600, y: 590), speed: 2000)
        rest(&snow, seconds: 3)
        let heights = snow.drifts[0].heights
        #expect(zip(heights, heights.dropFirst()).allSatisfy { abs($0 - $1) < 3.5 })
        #expect(amount(snow, 0...250) > amount(Self.snowedIn, 0...250) * 0.98)
    }

    /// Flakes that just landed on the ground go with the snow. Those on a window and elsewhere on the ground stay.
    @Test func freshFlakesGoToo() {
        var loose = LooseSnow(seed: 1)
        var ground = Self.snowedIn.drifts[0]
        let flake = Snowflake(position: .zero, depth: 1, sway: 0)
        for x in [350.0, 800] { loose.land(flake, at: CGPoint(x: x, y: 580), on: SnowLedge.ground) }
        loose.land(flake, at: CGPoint(x: 350, y: 300), on: 1)
        var wave = SnowWave(x: 300, speed: 2000)
        _ = wave.gather(to: 400, from: &ground, into: &loose)
        #expect(loose.crumbs.filter { $0.kind == .flake }.map(\.position.x) == [800, 350])
        #expect(loose.crumbs.count { $0.kind == .dust } == 6)
        var splash = SnowSplash(x: 780, side: 1, reach: 500)
        _ = splash.run(by: Self.frame * 2, over: &ground, into: &loose)
        #expect(loose.crumbs.filter { $0.kind == .flake }.map(\.position.x) == [350])
    }

    /// Frames in between would cost power all day.
    @Test func theOverlayCalmsDownAfterASweep() {
        var snow = Self.snowedIn
        move(&snow, from: CGPoint(x: 40, y: 590), to: CGPoint(x: 1160, y: 590), speed: 2200)
        #expect(snow.isSwept)
        #expect(!snow.isClear)
        rest(&snow, seconds: 3)
        #expect(!snow.isSwept && !snow.isStormy)
        #expect(snow.isClear)
    }

    /// The waves are the only snow left, and the overlay must not go away.
    @Test func aWaveCountsAsSnow() {
        var snow = Snowfall(size: Self.screen, seed: 5)
        for _ in 0..<(400 * 20) { snow.advance(by: 1.0 / 20, weather: Weather(amount: 1)) }
        for _ in 0..<(40 * 20) { snow.advance(by: 1.0 / 20, weather: Self.clear) }
        move(&snow, from: CGPoint(x: 40, y: 590), to: CGPoint(x: 1160, y: 590), speed: 4000) { snow in
            if snow.shownDrifts != snow.drifts { #expect(!snow.isClear) }
        }
    }

    // MARK: Calm snow

    /// A few frames of a stroke, and a dive.
    @Test(arguments: [(300.0, 590.0, 2000.0), (600, 540, 2200)])
    func calmSnowOnlyFades(x: Double, y: Double, speed: Double) {
        var snow = Self.snowedIn
        move(&snow, from: CGPoint(x: x, y: y), to: CGPoint(x: 600, y: 600), speed: speed, calm: true) { snow in
            #expect(!snow.isSwept)
            #expect(snow.shownDrifts == snow.drifts)
        }
        for _ in 0..<90 {
            snow.advance(by: Self.frame, weather: Weather(amount: 0, isCalm: true))
            #expect(snow.crumbs.isEmpty)
        }
        #expect(amount(snow, 400...550) < amount(Self.snowedIn, 400...550) * 0.02)
        // The dive reaches both sides, the stroke doesn't.
        if x < 600 { #expect(amount(snow, 0...60) > amount(Self.snowedIn, 0...60) * 0.95) }
        // It stops when the swept snow is gone, so new snow can settle there.
        let before = amount(snow, 1100...1150)
        for _ in 0..<60 { snow.advance(by: Self.frame, weather: Weather(amount: 0, isCalm: true)) }
        #expect(amount(snow, 1100...1150) > before * 0.99)
    }

    /// The trail of a thrown sweep doesn't turn into one that fades, or the snow beside it would go too.
    @Test func aStrokeLeavesOneTrailPerKindOfSnow() {
        var sweep = GroundSweep()
        var ground = Self.snowedIn.drifts[0]
        var loose = LooseSnow(seed: 1)
        for (x, isCalm) in [(200.0, false), (250, false), (300, false), (350, true), (400, true), (450, true)] {
            sweep.advance(
                by: Self.frame, pointer: CGPoint(x: x, y: 590), isCalm: isCalm, over: &ground, into: &loose)
        }
        #expect(sweep.trails.map(\.fades) == [false, true])
    }

    @Test func turningOnCalmSnowStopsTheWave() {
        var snow = Self.snowedIn
        move(&snow, from: CGPoint(x: 100, y: 590), to: CGPoint(x: 600, y: 590), speed: 2200)
        #expect(snow.shownDrifts != snow.drifts)
        snow.advance(by: Self.frame, weather: Weather(amount: 0, isCalm: true))
        #expect(snow.shownDrifts == snow.drifts)
    }

    /// The ground between two trails stays as it is.
    @Test func calmTrailsStayApart() {
        var snow = Self.snowedIn
        for x in [100.0, 1150] {
            snow.advance(by: Self.frame, weather: Weather(amount: 0, isCalm: true))
            move(
                &snow, from: CGPoint(x: x, y: 590), to: CGPoint(x: x < 600 ? x + 150 : x - 150, y: 590), speed: 3000,
                calm: true)
        }
        for _ in 0..<90 { snow.advance(by: Self.frame, weather: Weather(amount: 0, isCalm: true)) }
        #expect(amount(snow, 120...230) < 5 && amount(snow, 1020...1130) < 5)
        #expect(amount(snow, 450...800) > amount(Self.snowedIn, 450...800) * 0.98)
    }

    // MARK: A screen that changes

    /// The Dock moves, or the screen gets another resolution, right after a sweep.
    @Test(arguments: [false, true])
    func aScreenMayGetSmallerAfterASweep(isCalm: Bool) {
        var snow = Self.snowedIn
        move(&snow, from: CGPoint(x: 700, y: 590), to: CGPoint(x: 1190, y: 590), speed: 3000, calm: isCalm)
        for width in [1100.0, 500] {
            snow.resize(to: CGSize(width: width, height: 600))
            // The pointer stands still, but its coordinates change.
            snow.advance(
                by: Self.frame, weather: Weather(amount: 0, pointer: CGPoint(x: width - 10, y: 590), isCalm: isCalm))
            #expect(!snow.isSwept || !isCalm)
        }
        rest(&snow, seconds: 2)
        #expect(!snow.isSwept)
        #expect(amount(snow, 0...400) > amount(Self.snowedIn, 0...400) * 0.9)
    }

    @Test func movingTheDockIsNoStroke() {
        var snow = Self.snowedIn
        snow.advance(by: Self.frame, weather: Weather(amount: 0, pointer: CGPoint(x: 600, y: 590)))
        snow.resize(to: CGSize(width: 1120, height: 600))
        snow.advance(by: Self.frame, weather: Weather(amount: 0, pointer: CGPoint(x: 520, y: 590)))
        #expect(!snow.isSwept)
    }

    // MARK: Where

    @Test func onlyTheGroundIsSwept() {
        for (y, isSwept) in [(400.0, false), (521, true), (590, true), (660, true)] {
            #expect(Snowfall.isSwept(at: CGPoint(x: 100, y: y), height: 600) == isSwept)
        }
    }
}
