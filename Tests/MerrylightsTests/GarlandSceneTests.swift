import CoreGraphics
import MerryCore
import Testing

@testable import Merrylights

/// How the garland steps aside for the pointer: the side it is over fades, and the charms right at it fade at once.
/// The fade shortcut and the fade preview fade every charm on top of that.
@MainActor
struct GarlandSceneTests {
    private static let size = CGSize(width: 1920, height: 1080)
    private static let frame = 1.0 / Double(FrameRate.smooth.rawValue)

    private let scene = GarlandScene(sprites: Snapshots.makeRuntime().sprites)
    private var look = GarlandLook(garland: GarlandPreset.classic.garland, size: 46, fadedOpacity: 0.3)

    /// Draws `seconds` of frames with the pointer at `pointer` and returns the opacity of each charm, by its spot.
    private mutating func opacities(after seconds: Double, pointer: CGPoint?) throws -> [(Garland.Spot, Double)] {
        look.pointer = pointer
        for frame in 0..<Int(seconds / Self.frame) {
            scene.advance(by: Self.frame, time: Double(frame) * Self.frame, look: look, size: Self.size)
        }
        let layout = try #require(scene.layout)
        return layout.charms.map { charm in
            (charm.spot, scene.opacity(of: charm, at: charm.center(size: look.size), look: look))
        }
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
            look.takeoverBrightness = takeover
            scene.advance(by: Self.frame, time: 0, look: look, size: Self.size)
            var batch = SpriteBatch()
            scene.add(to: &batch, time: 0, look: look)
            return batch.sprites.count
        }
        let lit = sprites(.steady, nil)
        #expect(sprites(.steady, 0) < lit)
        #expect(sprites(.singAlong, 0) == sprites(.steady, 0))
        #expect(sprites(.singAlong, 1) == lit)
    }
}
