import MerryCore
import SwiftUI

/// The village as a still picture with living lights.
struct VillagePicture: NSViewRepresentable {
    final class Player {
        var village: Village
        private let backdrop = VillageBackdrop()

        init(village: Village) { self.village = village }

        func frame(size: CGSize, at date: Date) -> [SpriteBatch] {
            var batch = SpriteBatch()
            let time = date.timeIntervalSinceReferenceDate
            VillageArt.addStars(to: &batch, size: size, time: time)
            VillageArt.addLife(to: &batch, of: village, churchClock: ChurchClock(at: date), size: size, time: time)
            return [backdrop.batch(of: village, size: size), batch]
        }
    }

    let village: Village

    func makeCoordinator() -> Player { Player(village: village) }

    func makeNSView(context: Context) -> SpriteView { SpriteView(makeFrame: context.coordinator.frame) }

    func updateNSView(_ view: SpriteView, context: Context) { context.coordinator.village = village }
}

/// The parts of the village that stand still, as images. They are in the same frame as the lights, because light only
/// adds up with what is drawn before it.
final class VillageBackdrop {
    private typealias Drawn = (village: Village, size: CGSize, batch: SpriteBatch)
    private var whole: Drawn?
    private var land: Drawn?

    /// The sky and the land.
    func batch(of village: Village, size: CGSize) -> SpriteBatch {
        batch(of: village, size: size, kept: &whole) { context in
            VillageArt.drawSky(size: size, in: context)
            VillageArt.drawLand(of: village, size: size, in: context)
        }
    }

    /// The land again, which hides what is between the sky and the hills, such as a rocket that has just been launched.
    func landBatch(of village: Village, size: CGSize) -> SpriteBatch {
        batch(of: village, size: size, kept: &land) { context in
            VillageArt.drawLand(of: village, size: size, in: context)
        }
    }

    /// Draws a picture once and keeps it until the village or the size changes.
    private func batch(
        of village: Village, size: CGSize, kept: inout Drawn?,
        draw: @escaping (GraphicsContext) -> Void
    ) -> SpriteBatch {
        if let kept, kept.village == village, kept.size == size { return kept.batch }
        let image = Canvas { context, _ in draw(context) }.cgImage(size: size)
        let batch = SpriteBatch(
            sprites: [.image(0, in: CGRect(origin: .zero, size: size))], sheet: SpriteSheet([image]))
        kept = (village, size, batch)
        return batch
    }
}
