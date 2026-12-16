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
                image,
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
    @State private var scene: GarlandScene?

    var body: some View {
        // Read here, so the strip draws again once the scene exists.
        let scene = scene
        TimelineView(.animation(minimumInterval: 1.0 / 20)) { timeline in
            Canvas { context, canvas in
                guard let scene else { return }
                let time = timeline.date.timeIntervalSinceReferenceDate
                let look = GarlandLook(garland: Self.garland, size: size, twinkle: twinkle)
                // The layout wants a whole screen, so the strip shows only its top.
                let screen = CGSize(width: canvas.width, height: 600)
                scene.advance(by: 1.0 / 20, time: time, look: look, size: screen)
                scene.draw(in: context, time: time, look: look)
            }
        }
        .onAppear { if self.scene == nil, let sprites { self.scene = GarlandScene(sprites: sprites) } }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
