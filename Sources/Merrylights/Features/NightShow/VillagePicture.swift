import SwiftUI

/// The village as a still picture with living lights.
struct VillagePicture: NSViewRepresentable {
    func makeNSView(context: Context) -> SpriteView {
        let backdrop = VillageBackdrop()
        return SpriteView { size, date in
            var batch = SpriteBatch()
            let time = date.timeIntervalSinceReferenceDate
            VillageArt.addStars(to: &batch, size: size, time: time)
            VillageArt.addLife(to: &batch, size: size, time: time)
            return [backdrop.batch(size: size), batch]
        }
    }

    func updateNSView(_ view: SpriteView, context: Context) {}
}

/// The parts of the village that stand still, as one image. It is in the same frame as the lights, because light only
/// adds up with what is drawn before it.
final class VillageBackdrop {
    private var drawn: (size: CGSize, batch: SpriteBatch)?

    func batch(size: CGSize) -> SpriteBatch {
        if let drawn, drawn.size == size { return drawn.batch }
        let image = Canvas { context, size in VillageArt.drawBackdrop(size: size, in: context) }.cgImage(size: size)
        let batch = SpriteBatch(
            sprites: [.image(0, in: CGRect(origin: .zero, size: size))], sheet: SpriteSheet([image]))
        drawn = (size, batch)
        return batch
    }
}
