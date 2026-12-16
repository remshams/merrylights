import MerryCore
import SwiftUI

/// Everything a frame of the garland depends on.
struct GarlandLook: Equatable {
    var garland: Garland
    var size: Double
    var isRetro = false
    var twinkle = Twinkle()
    var notes: [SungNote]?
    /// Charms near this point turn see-through.
    var pointer: CGPoint?
    var wind = 0.0
    var effects = GarlandEffects()
}

/// What a running surprise does to the garland.
struct GarlandEffects: Equatable {
    struct Push: Equatable {
        var center: CGPoint
        var reach: CGFloat
        /// How hard, per second. Positive swings to the left.
        var strength: Double
    }

    /// 0 is a power cut, 1 is normal. Only fade it, because a flicker adds to the flashes of the pattern.
    var power = 1.0
    /// The charm that stays dark, counted as `HungCharm.order`.
    var brokenOrder: Int?
    var pushes: [Push] = []
}

/// The outlines of one cable. Finding them is slow and the cable doesn't move, so it happens once per layout.
private struct GarlandWire {
    let shadow: Path
    let cable: Path
    let twist: Path
    let retro: Path

    init(points: [CGPoint]) {
        let line = Path { $0.addLines(points) }
        shadow = line.strokedPath(StrokeStyle(lineWidth: 4.2))
        cable = line.strokedPath(StrokeStyle(lineWidth: 3))
        twist = line.strokedPath(StrokeStyle(lineWidth: 1.4, dash: [5, 4]))
        retro = line.strokedPath(StrokeStyle(lineWidth: 2))
    }
}

/// The garland of one screen with the motion of every charm on it.
final class GarlandScene {
    private static let pointerReach = 2.2

    private let sprites: CharmSprites
    private(set) var layout: GarlandLayout?
    private var laidOut: (garland: Garland, size: CGSize, charmSize: Double)?
    private var wires: [GarlandWire] = []
    private var swings: [Swing] = []
    private var lastPointer: CGPoint?

    init(sprites: CharmSprites) { self.sprites = sprites }

    /// Moves the charms. Call it once per frame before `draw`.
    func advance(by seconds: Double, time: Double, look: GarlandLook, size: CGSize) {
        let layout = updatedLayout(look, size: size)
        let pointerSpeed = lastPointer.flatMap { last in
            look.pointer.map { ($0.x - last.x) / max(seconds, 0.008) }
        }
        lastPointer = look.pointer
        for (index, charm) in layout.charms.enumerated() {
            guard charm.dangles else { continue }
            let center = charm.center(size: look.size)
            if let pointer = look.pointer, let pointerSpeed, abs(pointerSpeed) > 20,
                hypot(center.x - pointer.x, center.y - pointer.y) < look.size
            {
                // The pointer drags a charm along: moving right swings it right, which is a negative angle.
                swings[index].push(-min(max(pointerSpeed / 130, -5), 5))
            }
            for push in look.effects.pushes {
                let distance = hypot(center.x - push.center.x, center.y - push.center.y)
                guard distance < push.reach else { continue }
                swings[index].push(push.strength * seconds * (1 - distance / push.reach))
            }
            let breeze =
                look.wind * (0.6 + 0.4 * sin(time * 0.7 + Double(index) * 0.35)) + sin(time * 1.1 + Double(index)) * 0.5
            swings[index].advance(by: seconds, wind: -breeze)
        }
    }

    private func updatedLayout(_ look: GarlandLook, size: CGSize) -> GarlandLayout {
        if let layout, let laidOut, laidOut == (look.garland, size, look.size) { return layout }
        let layout = GarlandLayout(garland: look.garland, size: size, charmSize: look.size)
        self.layout = layout
        wires = layout.wires.map(GarlandWire.init)
        laidOut = (look.garland, size, look.size)
        if swings.count != layout.charms.count { swings = Array(repeating: Swing(), count: layout.charms.count) }
        return layout
    }

    func draw(in context: GraphicsContext, time: Double, look: GarlandLook) {
        guard let layout else { return }
        drawWires(look: look, in: context)
        for (index, charm) in layout.charms.enumerated() {
            let power = charm.order == look.effects.brokenOrder ? 0 : look.effects.power
            let level = look.twinkle.brightness(
                order: charm.order, of: layout.charms.count, variant: charm.variant, at: time, notes: look.notes)
            draw(
                charm, swing: charm.dangles ? swings[index].angle : 0, level: level * power, time: time, look: look,
                in: context)
        }
    }

    private func drawWires(look: GarlandLook, in context: GraphicsContext) {
        for wire in wires {
            if look.isRetro {
                context.fill(wire.retro, with: .color(Color(hex: 0x006633)))
            } else {
                context.fill(wire.shadow, with: .color(.black.opacity(0.35)))
                context.fill(wire.cable, with: .color(Paint.forest))
                context.fill(wire.twist, with: .color(Color(hex: 0x3FAE6A)))
            }
        }
    }

    private func draw(
        _ charm: HungCharm, swing: Double, level: Double, time: Double, look: GarlandLook, in context: GraphicsContext
    ) {
        let size = CGFloat(look.size)
        let center = charm.center(size: size, swing: swing)
        var context = context
        context.opacity = opacity(at: center, look: look)
        let angle = charm.isUpright ? (charm.dangles ? swing : 0) : charm.hangAngle + swing

        guard case .builtIn(let kind) = charm.charm else {
            drawImage(charm, isLit: true, at: center, angle: angle, look: look, opacity: 0.8 + 0.2 * level, in: context)
            return
        }
        if kind.changesPose {
            let isLit = pose(charm, level: level, time: time, isSinging: look.notes != nil)
            if isLit, let color = CharmArt.glow(kind, variant: charm.variant) {
                glow(kind, color: color, level: 0.7, at: center, angle: angle, look: look, in: context)
            }
            drawImage(charm, isLit: isLit, at: center, angle: angle, look: look, in: context)
            return
        }
        guard let color = CharmArt.glow(kind, variant: charm.variant) else {
            drawImage(charm, isLit: level > 0.5, at: center, angle: angle, look: look, in: context)
            return
        }
        drawImage(charm, isLit: false, at: center, angle: angle, look: look, in: context)
        // Retro bulbs are either on or off, like two icons that take turns.
        let shown = look.isRetro ? (level > 0.5 ? 1 : 0) : level
        drawImage(charm, isLit: true, at: center, angle: angle, look: look, opacity: shown, in: context)
        if !look.isRetro { glow(kind, color: color, level: level, at: center, angle: angle, look: look, in: context) }
    }

    /// Characters dance to the music. Without it they change their pose every few seconds.
    private func pose(_ charm: HungCharm, level: Double, time: Double, isSinging: Bool) -> Bool {
        if isSinging { return level > 0.45 }
        let period = 3 + 3 * scatter(charm.order, 3)
        return (time / period + scatter(charm.order, 4)).truncatingRemainder(dividingBy: 1) < 0.35
    }

    private func opacity(at center: CGPoint, look: GarlandLook) -> Double {
        guard let pointer = look.pointer else { return 1 }
        let distance = hypot(center.x - pointer.x, center.y - pointer.y) / look.size
        return min(1, max(0.16, (distance - 0.5) / (Self.pointerReach - 0.5)))
    }

    private func drawImage(
        _ charm: HungCharm, isLit: Bool, at center: CGPoint, angle: Double, look: GarlandLook, opacity: Double = 1,
        in context: GraphicsContext
    ) {
        guard opacity > 0.01,
            let image = sprites.image(
                for: charm.charm, variant: charm.variant, isLit: isLit, size: look.size, isRetro: look.isRetro)
        else { return }
        var context = context
        context.opacity *= opacity
        context.translateBy(x: center.x, y: center.y)
        context.rotate(by: .radians(angle))
        let side = look.size * CharmSprite.room
        let frame = CGRect(x: -side / 2, y: -side / 2, width: side, height: side)
        context.draw(look.isRetro ? image.interpolation(.none) : image, in: frame)
    }

    private func glow(
        _ kind: CharmKind, color: Color, level: Double, at center: CGPoint, angle: Double, look: GarlandLook,
        in context: GraphicsContext
    ) {
        let place = CharmArt.glowCenter(kind)
        let (x, y) = ((place.x - 32) / 64 * look.size, (place.y - 32) / 64 * look.size)
        let point = CGPoint(
            x: center.x + x * cos(angle) - y * sin(angle), y: center.y + x * sin(angle) + y * cos(angle))
        let reach: CGFloat = kind == .fairyLight || kind == .reindeer ? 0.75 : 1.15
        context.glow(at: point, radius: look.size * reach, color: color, strength: level * 0.85)
    }
}
