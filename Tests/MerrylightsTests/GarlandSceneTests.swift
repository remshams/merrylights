import CoreGraphics
import MerryCore
import Testing

@testable import Merrylights

/// How the garland steps aside for the pointer: the side it is over fades, and the charms right at it fade further.
@MainActor
struct GarlandSceneTests {
    private static let size = CGSize(width: 1920, height: 1080)
    private static let frame = 1.0 / Double(FrameRate.smooth.rawValue)

    private let scene = GarlandScene(sprites: Snapshots.makeRuntime().sprites)
    private var look = GarlandLook(garland: GarlandPreset.classic.garland, size: 46)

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
        let pointer = CGPoint(x: 960, y: 10)
        let opacities = try opacities(after: 1, pointer: pointer)
        let layout = try #require(scene.layout)
        let top = zip(layout.charms, opacities.map(\.1)).filter { $0.0.spot == .side(.top) }
        let nearest = try #require(
            top.min { abs($0.0.anchor.x - pointer.x) < abs($1.0.anchor.x - pointer.x) })
        let farthest = try #require(
            top.max { abs($0.0.anchor.x - pointer.x) < abs($1.0.anchor.x - pointer.x) })
        #expect(nearest.1 == GarlandScene.seeThrough)
        #expect(farthest.1 == SideFade.faded)
        for (spot, opacity) in opacities {
            switch spot {
            case .side(.top), .corner(.topLeft), .corner(.topRight): #expect(opacity <= SideFade.faded, "\(spot)")
            default: #expect(opacity == 1, "\(spot)")
            }
        }
    }

    @Test mutating func theRowComesBackAfterThePointerLeaves() throws {
        _ = try opacities(after: 1, pointer: CGPoint(x: 960, y: 10))
        let opacities = try opacities(after: 2, pointer: nil)
        #expect(opacities.allSatisfy { $0.1 == 1 })
    }
}
