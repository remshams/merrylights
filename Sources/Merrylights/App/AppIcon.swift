#if DEBUG
    import MerryCore
    import SwiftUI

    /// The app icon: one big red bulb on a snowy night. `scripts/make-icon.sh` turns it into `AppIcon.icns`.
    enum AppIcon {
        static func render() -> CGImage? {
            let renderer = ImageRenderer(
                content: Canvas { context, _ in draw(in: context) }.frame(width: 1024, height: 1024))
            renderer.scale = 1
            return renderer.cgImage
        }

        private static func draw(in context: GraphicsContext) {
            // macOS icons leave a margin of 100 points around an 824 point tile.
            let tile = Path(
                roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerRadius: 186, style: .continuous)
            var shadow = context
            shadow.addFilter(.shadow(color: .black.opacity(0.4), radius: 14, y: 10))
            shadow.fill(tile, with: .color(Color(hex: 0x14204D)))
            var night = context
            night.clip(to: tile)
            night.fill(
                tile,
                with: .linearGradient(
                    Gradient(colors: [Color(hex: 0x0B1238), Color(hex: 0x25377A), Color(hex: 0x6573B4)]),
                    startPoint: CGPoint(x: 512, y: 100), endPoint: CGPoint(x: 512, y: 924)))
            for index in 0..<46 {
                let depth = scatter(index, 3)
                night.fill(
                    .circle(100 + scatter(index, 1) * 824, 100 + scatter(index, 2) * 700, 3 + depth * 8),
                    with: .color(.white.opacity(0.35 + depth * 0.55)))
            }
            let snow = Path.curve([(60, 820), (300, 770), (560, 815), (800, 760), (980, 800)])
            var ground = snow
            ground.addLine(to: CGPoint(x: 980, y: 1000))
            ground.addLine(to: CGPoint(x: 60, y: 1000))
            night.fill(
                ground,
                with: .linearGradient(
                    Gradient(colors: [Paint.snow, Paint.shade]), startPoint: CGPoint(x: 512, y: 760),
                    endPoint: CGPoint(x: 512, y: 924)))
            let cable = Path.curve([(60, 205), (290, 262), (512, 282), (734, 262), (964, 205)])
            night.ink(cable, 26, Paint.forest)
            night.ink(cable, 12, Paint.pine)
            bulb(at: CGPoint(x: 236, y: 372), size: 260, variant: 1, in: night)
            bulb(at: CGPoint(x: 788, y: 372), size: 260, variant: 3, in: night)
            night.glow(at: CGPoint(x: 512, y: 560), radius: 470, color: CharmArt.bulbColors[0], strength: 0.95)
            night.picture(at: CGPoint(x: 512, y: 540), size: 600) {
                CharmArt.draw(.standardBulb, variant: 0, isLit: true, in: $0)
            }
            night.picture(at: CGPoint(x: 512, y: 272), size: 270) {
                CharmArt.draw(.holly, variant: 0, isLit: false, in: $0)
            }
        }

        private static func bulb(at center: CGPoint, size: CGFloat, variant: Int, in context: GraphicsContext) {
            context.glow(
                at: CGPoint(x: center.x, y: center.y + 20), radius: 190,
                color: CharmArt.bulbColors[variant], strength: 0.6)
            context.picture(at: center, size: size) {
                CharmArt.draw(.standardBulb, variant: variant, isLit: true, in: $0)
            }
        }
    }
#endif
