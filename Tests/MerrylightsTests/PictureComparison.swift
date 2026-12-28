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
}
