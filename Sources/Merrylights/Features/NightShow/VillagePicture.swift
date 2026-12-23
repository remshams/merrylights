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
            VillageArt.addLife(to: &batch, of: village, size: size, time: time)
            return [backdrop.batch(of: village, size: size), batch]
        }
    }

    let village: Village

    func makeCoordinator() -> Player { Player(village: village) }

    func makeNSView(context: Context) -> SpriteView { SpriteView(makeFrame: context.coordinator.frame) }

    func updateNSView(_ view: SpriteView, context: Context) { context.coordinator.village = village }
}

/// The parts of the village that stand still, as one image. It is in the same frame as the lights, because light only
/// adds up with what is drawn before it.
final class VillageBackdrop {
    private var drawn: (village: Village, size: CGSize, batch: SpriteBatch)?

    func batch(of village: Village, size: CGSize) -> SpriteBatch {
        if let drawn, drawn.village == village, drawn.size == size { return drawn.batch }
        let canvas = Canvas { context, size in VillageArt.drawBackdrop(of: village, size: size, in: context) }
        let image = canvas.cgImage(size: size)
        let batch = SpriteBatch(
            sprites: [.image(0, in: CGRect(origin: .zero, size: size))], sheet: SpriteSheet([image]))
        drawn = (village, size, batch)
        return batch
    }
}
