import MerryCore
import SwiftUI

/// A charm as a picture in the app's windows.
struct CharmView: View {
    @Environment(\.charmSprites) private var sprites
    let charm: Charm
    var variant = 0
    var isLit = true
    var size: CGFloat = 40

    var body: some View {
        Canvas { context, canvas in
            let image = sprites?.image(for: charm, variant: variant, isLit: isLit, size: size, isRetro: false)
            guard let image else { return }
            let side = size * CharmSprite.room
            context.draw(
                Image(decorative: image, scale: 2),
                in: CGRect(x: canvas.width / 2 - side / 2, y: canvas.height / 2 - side / 2, width: side, height: side))
        }
        .frame(width: size * CharmSprite.room, height: size * CharmSprite.room)
        .accessibilityHidden(true)
    }
}

extension EnvironmentValues {
    @Entry var charmSprites: CharmSprites?
}

/// A live strip of lights, for window headers and pattern samples.
struct LightStrip: View {
    private static let garland = Garland(top: [.builtIn(.standardBulb)])

    @Environment(\.charmSprites) private var sprites
    var twinkle = Twinkle(pattern: .twinkle, tempo: 0.5)
    var size = 26.0

    var body: some View {
        if let sprites {
            GarlandStrip(
                sprites: sprites, look: GarlandLook(garland: Self.garland, size: size, twinkle: twinkle)
            )
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

private struct GarlandStrip: NSViewRepresentable {
    final class Player {
        let scene: GarlandScene
        var look: GarlandLook
        private var lastFrame: Date?

        init(scene: GarlandScene, look: GarlandLook) {
            self.scene = scene
            self.look = look
        }

        func frame(size: CGSize, at date: Date) -> [SpriteBatch] {
            // The layout wants a whole screen, so the strip shows only its top.
            let screen = CGSize(width: size.width, height: 600)
            let time = date.timeIntervalSinceReferenceDate
            scene.advance(by: date.timeIntervalSince(lastFrame ?? date), time: time, look: look, size: screen)
            lastFrame = date
            var batch = SpriteBatch()
            scene.add(to: &batch, time: time, look: look)
            return [batch]
        }
    }

    let sprites: CharmSprites
    let look: GarlandLook

    func makeCoordinator() -> Player { Player(scene: GarlandScene(sprites: sprites), look: look) }

    func makeNSView(context: Context) -> SpriteView {
        SpriteView(makeFrame: context.coordinator.frame)
    }

    func updateNSView(_ view: SpriteView, context: Context) { context.coordinator.look = look }
}
