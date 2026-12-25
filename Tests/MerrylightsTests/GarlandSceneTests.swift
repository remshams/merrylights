import CoreGraphics
import Foundation
import MerryCore
import Testing

@testable import Merrylights

/// How the garland steps aside for the pointer: the side it is over fades, and the charms right at it fade at once.
/// The fade shortcut and the fade preview fade every charm on top of that.
@MainActor
struct GarlandSceneTests {
    private static let size = CGSize(width: 1920, height: 1080)
    private static let frame = 1.0 / Double(FrameRate.smooth.rawValue)

    /// When a frame shows.
    private static func date(of frame: Int) -> Date {
        Date(timeIntervalSinceReferenceDate: 829_123_456 + Double(frame) * Self.frame)
    }

    private let scene = GarlandScene(sprites: Snapshots.makeRuntime().sprites)
    private var look = GarlandLook(garland: GarlandPreset.classic.garland, size: 46, fadedOpacity: 0.3)

    /// Draws `seconds` of frames with the pointer at `pointer` and returns the opacity of each charm, by its spot.
    private mutating func opacities(after seconds: Double, pointer: CGPoint?) throws -> [(Garland.Spot, Double)] {
        look.pointer = pointer
        for frame in 0..<Int(seconds / Self.frame) {
            scene.advance(by: Self.frame, to: Self.date(of: frame), look: look, size: Self.size)
        }
        let layout = try #require(scene.layout)
        return zip(layout.charms, scene.poses).map { ($0.spot, $1.opacity) }
    }

    @Test mutating func thePointerOverTheTopFadesTheRowAndClearsTheCharmsAtIt() throws {
        _ = try opacities(after: Self.frame, pointer: nil)
        let layout = try #require(scene.layout)
        let top = layout.charms.filter { $0.spot == .side(.top) }
        // The pointer rests on a charm in the middle of the top, so the charms at both ends are far from it.
        let touched = try #require(
            top.min { abs($0.anchor.x - Self.size.width / 2) < abs($1.anchor.x - Self.size.width / 2) })
        // The first frame tells the two fades apart: the charm at the pointer is clear while its side has just started.
        let atOnce = try self.opacities(after: Self.frame, pointer: touched.center(size: look.size))
        for (charm, (_, opacity)) in zip(layout.charms, atOnce) {
            if charm == touched { #expect(opacity == look.fadedOpacity) }
            if charm == top.first || charm == top.last { #expect(opacity > look.fadedOpacity) }
        }
        let opacities = try opacities(after: 1, pointer: touched.center(size: look.size))
        for (charm, (spot, opacity)) in zip(layout.charms, opacities) {
            if charm == touched || charm == top.first || charm == top.last {
                #expect(opacity == look.fadedOpacity)
            }
            switch spot {
            case .side(.top), .corner(.topLeft), .corner(.topRight): #expect(opacity <= look.fadedOpacity, "\(spot)")
            default: #expect(opacity == 1, "\(spot)")
            }
        }
    }

    @Test mutating func theRowComesBackAfterThePointerLeaves() throws {
        _ = try opacities(after: 1, pointer: CGPoint(x: 960, y: 10))
        let opacities = try opacities(after: 2, pointer: nil)
        #expect(opacities.allSatisfy { $0.1 == 1 })
    }

    @Test mutating func aGarlandThatShowsUpFadedDoesNotLightUpFirst() throws {
        look.isFaded = true
        let opacities = try opacities(after: Self.frame, pointer: nil)
        #expect(opacities.allSatisfy { abs($0.1 - look.fadedOpacity) < 1e-9 })
    }

    /// The pointer over the top doesn't keep the other sides from fading.
    @Test mutating func theShortcutFadesEveryCharmWhileThePointerIsOverASide() throws {
        look.isFaded = true
        let opacities = try opacities(after: 1, pointer: CGPoint(x: Self.size.width / 2, y: 10))
        for (spot, opacity) in opacities {
            #expect(abs(opacity - look.fadedOpacity) < 1e-9, "\(spot)")
        }
    }

    /// A light that is off has no lit picture and no glow.
    @Test func everyLightHasTheBrightnessOfATakeover() {
        func sprites(_ pattern: TwinklePattern, _ takeover: Double?) -> Int {
            var look = look
            look.twinkle = Twinkle(pattern: pattern)
            look.takeover = takeover.map { LightSignal($0) }
            // Far enough apart that the flash limit holds nothing back.
            scene.advance(by: 1, to: Self.date(of: 0), look: look, size: Self.size)
            var batch = SpriteBatch()
            scene.add(to: &batch, look: look)
            return batch.sprites.count
        }
        let lit = sprites(.steady, nil)
        #expect(sprites(.steady, 0) < lit)
        #expect(sprites(.singAlong, 0) == sprites(.steady, 0))
        #expect(sprites(.singAlong, 1) == lit)
    }

    /// Bulbs all around, also in the corners.
    private static let bulbs = Garland(
        top: [.builtIn(.standardBulb)], right: [.builtIn(.standardBulb)], bottom: [.builtIn(.standardBulb)],
        left: [.builtIn(.standardBulb)],
        corners: Dictionary(uniqueKeysWithValues: Garland.Corner.allCases.map { ($0, .builtIn(.standardBulb)) }))

    private static func isInCorner(_ charm: HungCharm) -> Bool {
        if case .corner = charm.spot { true } else { false }
    }

    /// Drives the garland with a look for each frame and returns the most flashes of a light in a second. A light
    /// flashes when it gets visibly brighter, by a tenth of the full brightness. When `change` moves the charms, only the
    /// ones in the corners stay the same.
    private func mostFlashesInASecond(inCorners: Bool = false, _ change: (Int, inout GarlandLook) -> Void) throws -> Int
    {
        var look = look
        var levels: [[Double]] = []
        for frame in 0..<200 {
            change(frame, &look)
            scene.advance(by: Self.frame, to: Self.date(of: frame), look: look, size: Self.size)
            let lights = zip(try #require(scene.layout).charms, scene.lights)
            levels.append(lights.filter { !inCorners || Self.isInCorner($0.0) }.map(\.1.brightness))
        }
        let count = try #require(levels.first).count
        #expect(levels.allSatisfy { $0.count == count })
        return (0..<count).map { light in
            FlashCount.most(in: levels.map { $0[light] }, change: 0.1, window: Int(FlashLimit.window / Self.frame))
        }.max() ?? 0
    }

    /// A new twinkle has no memory of the place in the pattern, so each frame shows an unrelated one.
    @Test(arguments: TwinklePattern.allCases)
    func aPatternThatJumpsFlashesNoLightMoreThanTwiceASecond(pattern: TwinklePattern) throws {
        let most = try mostFlashesInASecond { frame, look in
            look.twinkle = Twinkle(pattern: pattern, tempo: Double(frame) / 200)
        }
        // A steady light doesn't jump, so it only comes on.
        #expect(most == (pattern == .steady ? 1 : 2))
    }

    /// Issue 26: each step of the slider moved the pattern to an unrelated place, and the flash limit made a stutter of
    /// it. The patterns without a hard edge show that best: no light may change faster than at the fastest tempo. The
    /// limit holds some lights back while they come up, so the first two seconds don't count.
    @Test(arguments: [TwinklePattern.breathe, .wave])
    func draggingTheTempoDoesNotStutter(pattern: TwinklePattern) {
        func biggestStep(_ tempo: (Int) -> Double) -> Double {
            let scene = GarlandScene(sprites: Snapshots.makeRuntime().sprites)
            var look = look
            look.garland = Self.bulbs
            look.twinkle = Twinkle(pattern: pattern, tempo: tempo(0))
            var last: [Double]?
            return (0..<200).map { frame in
                look.twinkle.setTempo(tempo(frame), at: Self.date(of: frame))
                scene.advance(by: Self.frame, to: Self.date(of: frame), look: look, size: Self.size)
                let levels = scene.lights.map(\.brightness)
                defer { last = levels }
                return zip(last ?? levels, levels).map { abs($0 - $1) }.max() ?? 0
            }.dropFirst(Int(2 / Self.frame)).max() ?? 0
        }
        let fastest = biggestStep { _ in 1 }
        #expect(fastest > 0)
        #expect(biggestStep { Double($0) / 200 } <= fastest)
    }

    /// Each part is calm by itself, and they add up.
    @Test(arguments: [true, false])
    func aPatternASurpriseAndATakeoverTogetherFlashNoLightMoreThanTwiceASecond(isRetro: Bool) throws {
        let most = try mostFlashesInASecond { frame, look in
            look.isRetro = isRetro
            look.twinkle = Twinkle(pattern: .alternate, tempo: 1)
            look.effects.power = frame.isMultiple(of: 3) ? 0 : 1
            look.takeover = frame % 7 < 3 ? LightSignal(1) : nil
        }
        #expect(most == 2)
    }

    /// A tap of the fade shortcut takes the garland away and brings it back, on top of what the pattern does.
    @Test(arguments: [TwinklePattern.steady, .alternate])
    func tappingTheFadeShortcutFlashesNoLightMoreThanTwiceASecond(pattern: TwinklePattern) throws {
        let most = try mostFlashesInASecond { frame, look in
            look.twinkle = Twinkle(pattern: pattern, tempo: 1)
            look.isFaded = frame % 5 < 2
        }
        #expect(most == 2)
    }

    /// The slider changes how many charms hang, so a corner gets another place in the order, over and over.
    @Test(arguments: [TwinklePattern.alternate, .twinkle, .chase])
    func draggingTheSizeFlashesNoLightMoreThanTwiceASecond(pattern: TwinklePattern) throws {
        let most = try mostFlashesInASecond(inCorners: true) { frame, look in
            look.garland = Self.bulbs
            look.twinkle = Twinkle(pattern: pattern, tempo: 0.35)
            look.size = 28 + Double(frame) * 0.28
        }
        #expect(most == 2)
    }

    /// The tests above look at `lights`, so the drawing must not make something else of them while a fade moves.
    @Test func aRetroBulbIsDrawnAsBrightAsItsLight() {
        var look = look
        look.garland = Self.bulbs
        look.isRetro = true
        look.twinkle = Twinkle(pattern: .steady)
        look.fadedOpacity = GarlandStore.defaultFadedOpacity
        var heldBack = 0
        for frame in 0..<200 {
            look.effects.power = frame == 0 ? 0 : 1
            look.isFaded = frame % 5 > 2
            scene.advance(by: Self.frame, to: Self.date(of: 0), look: look, size: Self.size)
            var batch = SpriteBatch()
            scene.add(to: &batch, look: look)
            // The dark bulbs have the opacity that the fades leave, and the lit ones on top have the light.
            let drawn = batch.sprites.reduce(0) { $0 + Double($1.color.w) }
            let bulbs = scene.poses.reduce(0) { $0 + $1.opacity }
            let light = scene.lights.reduce(0) { $0 + $1.brightness }
            #expect(abs(drawn - bulbs - light) < 0.01, "frame \(frame)")
            if light > 0, light < bulbs - 0.01 { heldBack += 1 }
        }
        #expect(heldBack > 0)
    }
}
