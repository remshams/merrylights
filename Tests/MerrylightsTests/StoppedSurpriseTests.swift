import CoreGraphics
import MerryCore
import SwiftUI
import Testing

@testable import Merrylights

/// What the overlay draws after the user stopped a surprise.
@MainActor
struct StoppedSurpriseTests {
    private static let size = CGSize(width: 1280, height: 720)
    private static let start = Date(timeIntervalSinceReferenceDate: 829_000_000)
    /// `SurpriseShow.hasFigures` lives on the main actor, where the arguments of a test can't read it.
    private nonisolated static let skies: [Surprise] = [.northernLights, .shootingStar, .fireworks, .pictureRockets]
    private nonisolated static let figures = Surprise.allCases.filter { !skies.contains($0) }

    /// Seconds until what only fades is gone. Dates this far from the reference date aren't exact, so a little more.
    private static let faded = Farewell.fade + 0.01

    private let charms = Snapshots.makeRuntime().sprites

    /// The surprise without snow, and without garland unless asked.
    private func decorations(_ surprise: Surprise, reducesMotion: Bool = false, garland: Bool = false) -> Decorations {
        Decorations(
            look: GarlandLook(garland: GarlandPreset.classic.garland, size: 46), showsGarland: garland,
            weather: Weather(amount: 0), squallCount: 0,
            performance: Performance(surprise: surprise, start: Self.start),
            reducesMotion: reducesMotion)
    }

    private func still(_ surprise: Surprise) throws -> Date {
        Self.start.addingTimeInterval(try #require(surprise.show.stills.first).time)
    }

    /// The scene `age` seconds after a stop at the surprise's first still.
    private func stopped(_ surprise: Surprise, age: Double, reducesMotion: Bool = false) throws -> (
        sprites: [Sprite], canvas: Double
    ) {
        let scene = ScreenScene(sprites: charms)
        // Some shows need the garland, such as the one with the bulb. It hangs before the show and gives them its layout.
        var decorations = decorations(surprise, reducesMotion: reducesMotion, garland: true)
        let stop = try still(surprise)
        scene.advance(decorations, size: Self.size, to: stop)
        decorations.performance?.stop(at: stop)
        scene.advance(decorations, size: Self.size, to: stop)
        let date = stop.addingTimeInterval(age)
        let all = scene.sprites(decorations, size: Self.size, date: date).flatMap(\.sprites)
        var bare = decorations
        bare.performance = nil
        let garland = scene.sprites(bare, size: Self.size, date: date).flatMap(\.sprites).count
        return (
            Array(all.dropFirst(garland)),
            try canvas(of: scene, decorations, at: date)
        )
    }

    /// How much the surprise covers in front of the garland.
    private func canvas(of scene: ScreenScene, _ decorations: Decorations, at date: Date) throws -> Double {
        let view = Canvas { context, size in
            scene.drawSurprise(decorations, in: context, size: size, date: date)
        }
        return try cover(of: try #require(view.cgImage(size: Self.size, scale: 0.5)))
    }

    /// The sum of the alpha of an image, from 0 to 1 for each pixel.
    private func cover(of image: CGImage) throws -> Double {
        let bitmap = try #require(CGContext.sprite(width: image.width, height: image.height))
        bitmap.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        let data = try #require(bitmap.data)
        return (0..<image.height).reduce(0) { sum, row in
            (0..<image.width).reduce(sum) {
                $0 + Double(data.load(fromByteOffset: row * bitmap.bytesPerRow + $1 * 4 + 3, as: UInt8.self)) / 255
            }
        }
    }

    @Test func theListOfSkiesIsComplete() {
        #expect(Set(Self.skies) == Set(Surprise.allCases.filter { !$0.show.hasFigures }))
    }

    @Test(arguments: figures)
    func everyFigureCrumblesIntoFlakesThatMelt(surprise: Surprise) throws {
        let atOnce = try stopped(surprise, age: 0)
        #expect(atOnce.canvas > 0, "\(surprise) shows no figure to crumble")
        let loose = try stopped(surprise, age: 0.25)
        #expect(loose.canvas == 0, "\(surprise) still stands")
        #expect(loose.sprites.count > 20, "\(surprise) left \(loose.sprites.count) flakes")
        #expect(loose.sprites.count <= 2 * Crumble.mostFlakes)
        let gone = try stopped(surprise, age: Performance.farewell)
        #expect(gone.canvas == 0)
        #expect(gone.sprites.isEmpty, "\(surprise) left \(gone.sprites.count) flakes")
    }

    @Test(arguments: figures)
    func withReducedMotionFiguresOnlyFade(surprise: Surprise) throws {
        let whole = try stopped(surprise, age: 0, reducesMotion: true)
        let half = try stopped(surprise, age: Farewell.fade / 2, reducesMotion: true)
        #expect(abs(half.canvas - whole.canvas / 2) < whole.canvas * 0.02)
        #expect(half.sprites.isEmpty)
        #expect(try stopped(surprise, age: Self.faded, reducesMotion: true).canvas == 0)
    }

    @Test(arguments: skies)
    func everySkyFadesWithoutFlakes(surprise: Surprise) throws {
        func light(_ age: Double) throws -> Double {
            let scene = ScreenScene(sprites: charms)
            var decorations = decorations(surprise)
            let stop = try still(surprise)
            decorations.performance?.stop(at: stop)
            let date = stop.addingTimeInterval(age)
            scene.advance(decorations, size: Self.size, to: date)
            let sky = scene.sprites(decorations, size: Self.size, date: date).flatMap(\.sprites)
            return try sky.reduce(canvas(of: scene, decorations, at: date)) { $0 + Double($1.color.w) }
        }
        let whole = try light(0)
        #expect(whole > 0, "\(surprise) shows nothing")
        let half = try light(Farewell.fade / 2)
        #expect(abs(half - whole / 2) < whole * 0.05)
        #expect(try light(Self.faded) == 0)
    }

    /// Whenever the user stops a show, its lights come back once and stay.
    @Test(arguments: Surprise.allCases)
    func theLightsComeBackOnceAfterAStop(surprise: Surprise) {
        let layout = GarlandLayout(garland: GarlandPreset.classic.garland, size: Self.size, charmSize: 46)
        for time in stride(from: 0, to: surprise.duration, by: 0.5) {
            var last = [Double](repeating: 0, count: layout.charms.count)
            for age in [0, 0.2, 0.4, 0.6, Performance.farewell] {
                let effects = StageSet(
                    size: Self.size, time: time, surprise: surprise, seed: 0, garland: layout, fortune: .snail,
                    newYear: 2027,
                    farewell: Farewell(age: age, crumbles: true)
                ).effects
                #expect(effects.pushes.isEmpty)
                let powers = layout.charms.map(effects.power)
                #expect(zip(last, powers).allSatisfy(<=), "\(surprise) at \(time)")
                last = powers
            }
            #expect(last.allSatisfy { $0 == 1 }, "\(surprise) at \(time)")
        }
    }

    @Test(arguments: figures)
    func aClickCountsOnAFigureAndNotFarFromIt(surprise: Surprise) throws {
        let set = StageSet(
            size: Self.size, time: try #require(surprise.show.stills.first).time, surprise: surprise, seed: 0,
            garland: GarlandLayout(garland: GarlandPreset.classic.garland, size: Self.size, charmSize: 46),
            fortune: .snail, newYear: 2027)
        let area = CGRect(origin: .zero, size: Self.size)
        let figure = SurprisePicture(set, area: area, spacing: 5).pixels.map(\.place)
        try #require(!figure.isEmpty)
        let onIt = figure[figure.count / 2]
        #expect(SurprisePicture.hasFigure(set, at: onIt), "\(surprise) at \(onIt)")
        let farthest = stride(from: 40.0, to: Self.size.width, by: 80).flatMap { x in
            stride(from: 40.0, to: Self.size.height, by: 80).map { CGPoint(x: x, y: $0) }
        }.max { distance(from: $0, to: figure) < distance(from: $1, to: figure) }
        let beside = try #require(farthest)
        #expect(!SurprisePicture.hasFigure(set, at: beside), "\(surprise) at \(beside)")
    }

    private func distance(from point: CGPoint, to figure: [CGPoint]) -> CGFloat {
        figure.map { hypot($0.x - point.x, $0.y - point.y) }.min() ?? 0
    }

    @Test func theToleranceReachesALittleBesideAFigure() throws {
        // The wreath hangs in the middle, so its right end is on the stage.
        let set = StageSet(
            size: Self.size, time: 7, surprise: .adventWreath, seed: 0, garland: nil, fortune: .snail, newYear: 2027)
        let area = CGRect(origin: .zero, size: Self.size)
        let right = try #require(SurprisePicture(set, area: area, spacing: 1).pixels.max { $0.place.x < $1.place.x })
        let reach = SurprisePicture.tolerance
        #expect(SurprisePicture.hasFigure(set, at: CGPoint(x: right.place.x + reach - 2, y: right.place.y)))
        #expect(!SurprisePicture.hasFigure(set, at: CGPoint(x: right.place.x + reach + 2, y: right.place.y)))
    }

    /// The candles of the wreath stand above its middle.
    @Test(arguments: skies + [.adventWreath])
    func theSceneKnowsWhichClicksCount(surprise: Surprise) throws {
        let scene = ScreenScene(sprites: charms)
        let date = try still(surprise)
        func hits(behind windows: [CGRect]) -> Int {
            stride(from: 10.0, to: Self.size.height, by: 20).count { y in
                scene.hasFigure(
                    decorations(surprise), at: CGPoint(x: Self.size.width / 2, y: y), behind: windows, size: Self.size,
                    date: date)
            }
        }
        #expect((hits(behind: []) > 0) == (surprise == .adventWreath))
        #expect(hits(behind: [CGRect(origin: .zero, size: Self.size)]) == 0)
    }

    /// Escape belongs to the app in front while its windows hide the whole surprise.
    @Test func aSurpriseBehindTheWindowsIsNotSeen() throws {
        let scene = ScreenScene(sprites: charms)
        let date = try still(.train)
        func isSeen(_ surprise: Surprise, behind windows: [CGRect]) -> Bool {
            scene.showsSurprise(decorations(surprise), behind: windows, size: Self.size, date: date)
        }
        let (top, bottom) = CGRect(origin: .zero, size: Self.size).divided(atDistance: 300, from: .minYEdge)
        #expect(isSeen(.train, behind: []))
        #expect(isSeen(.train, behind: [top]))
        #expect(!isSeen(.train, behind: [bottom]))
        #expect(isSeen(.northernLights, behind: [bottom]))
    }

    /// The bulb takes the light before anybody comes to look, and that is already in the way.
    @Test func aSurpriseThatDarkensTheGarlandIsSeen() {
        let scene = ScreenScene(sprites: charms)
        let decorations = decorations(.burnedOutBulb, garland: true)
        let dark = Self.start.addingTimeInterval(2)
        scene.advance(decorations, size: Self.size, to: dark)
        let (top, bottom) = CGRect(origin: .zero, size: Self.size).divided(atDistance: 300, from: .minYEdge)
        #expect(scene.showsSurprise(decorations, behind: [bottom], size: Self.size, date: dark))
        #expect(scene.showsSurprise(decorations, behind: [top], size: Self.size, date: dark))
        #expect(!scene.showsSurprise(decorations, behind: [top, bottom], size: Self.size, date: dark))
    }
}
