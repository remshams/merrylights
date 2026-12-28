import CoreGraphics
import Foundation
import MerryCore
import SwiftUI
import Testing

@testable import Merrylights

/// Compares what two moments of a surprise look like.
@MainActor
enum PictureComparison {
    static func picture(of batch: SpriteBatch, size: CGSize) throws -> Data {
        let image = try #require(SpriteRenderer.shared?.image(of: [batch], size: size, scale: 0.5))
        return try #require(image.dataProvider?.data as Data?)
    }

    static func picture(size: CGSize, _ draw: @escaping (GraphicsContext) -> Void) throws -> Data {
        let canvas = Canvas { context, _ in draw(context) }
        return try #require(canvas.cgImage(size: size, scale: 0.5)?.dataProvider?.data as Data?)
    }

    /// Whether something else is to be seen. The same picture isn't always drawn with exactly the same colors.
    static func differ(_ one: Data, _ other: Data) -> Bool {
        let changed = zip(one, other).count { abs(Int($0) - Int($1)) > 40 }
        return one.count != other.count || changed > one.count / 1000
    }

    /// Whether a surprise looks different a year later, on its whole way from the performance to the screen.
    static func theYearShows(in surprise: Surprise, at time: Double, size: CGSize) throws -> Bool {
        let scene = ScreenScene(sprites: Snapshots.makeRuntime().sprites)
        func picture(in year: Int) throws -> Data {
            let start = try #require(Calendar.current.date(from: DateComponents(year: year, month: 12, day: 30)))
            let decorations = Decorations(
                look: GarlandLook(garland: GarlandPreset.classic.garland, size: 46), showsGarland: false,
                weather: Weather(amount: 0), squallCount: 0, performance: Performance(surprise: surprise, start: start))
            let date = start.addingTimeInterval(time)
            if surprise.isSky {
                let sprites = scene.sprites(decorations, size: size, date: date).flatMap(\.sprites)
                return try self.picture(of: SpriteBatch(sprites: sprites), size: size)
            }
            return try self.picture(size: size) {
                scene.drawSurprise(decorations, in: $0, size: size, date: date)
            }
        }
        return differ(try picture(in: 2026), try picture(in: 2027))
    }
}
