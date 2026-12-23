import MerryCore
import SwiftUI

/// Everything a frame of the garland depends on.
struct GarlandLook: Equatable {
    var garland: Garland
    var size: Double
    var isRetro = false
    var twinkle = Twinkle()
    var notes: [SungNote]?
    /// The brightness of every light, or nil while each one follows the twinkle. Characters keep their pose, which
    /// changes only every few seconds. See `Season.takeoverBrightness`.
    var takeoverBrightness: Double?
    /// Charms near this point turn see-through, and the side it is over fades. See `SideFade`.
    var pointer: CGPoint?
    /// True while every charm is faded, by the fade shortcut or the fade preview.
    var isFaded = false
    /// The opacity of a faded charm.
    var fadedOpacity = GarlandStore.defaultFadedOpacity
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

    func power(of charm: HungCharm) -> Double { charm.order == brokenOrder ? 0 : power }
}

/// What one hung charm is put together from, worked out once per layout.
private struct CharmParts {
    /// Numbers in the sprite sheet. Nil when the picture is missing.
    var dark: Int?
    var lit: Int?
    var glow: SIMD4<Float>?
    /// The way from the middle of the charm to its light, and how far the light reaches.
    var glowOffset = CGPoint.zero
    var glowReach: CGFloat = 0
}

/// The garland of one screen with the motion of every charm on it.
final class GarlandScene {
    private static let pointerReach = 2.2
    /// The strongest breeze stays below this angle. Beyond it, something pushed the charm.
    private static let calmAngle = 0.1

    private let sprites: CharmSprites
    private(set) var layout: GarlandLayout?
    private var laidOut: (garland: Garland, size: CGSize, charmSize: Double, isRetro: Bool)?
    private var wires: [Sprite] = []
    private var parts: [CharmParts] = []
    private var sheet: SpriteSheet?
    private var swings: [Swing] = []
    private var sideFade = SideFade()
    private var lastPointer: CGPoint?
    private var shortcutFade = ShortcutFade()

    init(sprites: CharmSprites) { self.sprites = sprites }

    /// True while the pointer or a surprise has set a charm swinging.
    var isSwinging: Bool { swings.contains { abs($0.angle) > Self.calmAngle } }

    /// Moves the charms. Call it once per frame before `add`.
    func advance(by seconds: Double, time: Double, look: GarlandLook, size: CGSize) {
        // The first frame of a garland that shows up faded, as in the fade preview while the lights are off.
        if layout == nil, look.isFaded { shortcutFade = ShortcutFade(isFaded: true) }
        let layout = updatedLayout(look, size: size)
        shortcutFade.advance(by: seconds, isFaded: look.isFaded)
        let pointerSpeed = lastPointer.flatMap { last in
            look.pointer.map { ($0.x - last.x) / max(seconds, 0.008) }
        }
        lastPointer = look.pointer
        sideFade.advance(
            by: seconds, pointer: look.pointer, size: size, charmSize: look.size, faded: look.fadedOpacity)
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
        let wanted = (look.garland, size, look.size, look.isRetro)
        if let layout, let laidOut, laidOut == wanted { return layout }
        let layout = GarlandLayout(garland: look.garland, size: size, charmSize: look.size)
        self.layout = layout
        laidOut = wanted
        wires = layout.wires.flatMap { wire in
            var distance: CGFloat = 0
            return zip(wire, wire.dropFirst()).map { start, end in
                defer { distance += hypot(end.x - start.x, end.y - start.y) }
                return Sprite.wire(from: start, to: end, distance: distance, isRetro: look.isRetro)
            }
        }
        loadSprites(for: layout, look: look)
        if swings.count != layout.charms.count { swings = Array(repeating: Swing(), count: layout.charms.count) }
        return layout
    }

    private func loadSprites(for layout: GarlandLayout, look: GarlandLook) {
        var images: [CGImage] = []
        func slice(_ charm: HungCharm, isLit: Bool) -> Int? {
            let image = sprites.image(
                for: charm.charm, variant: charm.variant, isLit: isLit, size: look.size, isRetro: look.isRetro)
            guard let image else { return nil }
            // The same charm returns the same image object, so each one is on the sheet once.
            if let slice = images.firstIndex(where: { $0 === image }) { return slice }
            images.append(image)
            return images.count - 1
        }
        parts = layout.charms.map { charm in
            guard case .builtIn(let kind) = charm.charm else { return CharmParts(lit: slice(charm, isLit: true)) }
            let place = CharmArt.glowCenter(kind)
            return CharmParts(
                dark: slice(charm, isLit: false), lit: slice(charm, isLit: true),
                glow: CharmArt.glow(kind, variant: charm.variant)?.components,
                glowOffset: CGPoint(x: (place.x - 32) / 64 * look.size, y: (place.y - 32) / 64 * look.size),
                glowReach: look.size * (kind == .fairyLight || kind == .reindeer ? 0.75 : 1.15))
        }
        sheet = SpriteSheet(images, isPixelated: look.isRetro)
    }

    /// Adds the cable, the charms and their light to a frame.
    func add(to batch: inout SpriteBatch, time: Double, look: GarlandLook) {
        guard let layout else { return }
        batch.sheet = sheet
        batch.sprites += wires
        for (index, charm) in layout.charms.enumerated() {
            let level =
                look.takeoverBrightness
                ?? look.twinkle.brightness(
                    order: charm.order, of: layout.charms.count, variant: charm.variant, at: time, notes: look.notes)
            let power = look.effects.power(of: charm)
            add(
                charm, parts[index], swing: charm.dangles ? swings[index].angle : 0, level: level * power, time: time,
                look: look, to: &batch)
        }
    }

    private func add(
        _ charm: HungCharm, _ parts: CharmParts, swing: Double, level: Double, time: Double, look: GarlandLook,
        to batch: inout SpriteBatch
    ) {
        let center = charm.center(size: look.size, swing: swing)
        let angle = charm.isUpright ? swing : charm.hangAngle + swing
        let opacity = opacity(of: charm, at: center, look: look)
        let frame = CGRect.square(around: center, side: look.size * CharmSprite.room)

        func image(_ slice: Int?, _ strength: Double = 1) {
            guard let slice, opacity * strength > 0.01 else { return }
            batch.sprites.append(
                .image(slice, in: frame, opacity: opacity * strength).turned(by: angle, around: center))
        }
        func glow(_ strength: Double) {
            guard let color = parts.glow, strength > 0.01 else { return }
            let point = CGPoint(x: center.x + parts.glowOffset.x, y: center.y + parts.glowOffset.y)
            batch.sprites.append(
                .glow(at: point, radius: parts.glowReach, color: color, strength: strength * 0.85 * opacity)
                    .turned(by: angle, around: center))
        }

        guard case .builtIn(let kind) = charm.charm else {
            image(parts.lit, 0.8 + 0.2 * level)
            return
        }
        if kind.changesPose {
            let isLit = pose(charm, level: level, time: time, isSinging: look.notes != nil)
            if isLit { glow(0.7) }
            image(isLit ? parts.lit : parts.dark)
        } else if parts.glow == nil {
            image(level > 0.5 ? parts.lit : parts.dark)
        } else if look.isRetro {
            // Retro bulbs are either on or off, like two icons that take turns.
            image(parts.dark)
            if level > 0.5 { image(parts.lit) }
        } else {
            image(parts.dark)
            image(parts.lit, level)
            glow(level)
        }
    }

    /// Characters dance to the music. Without it they change their pose every few seconds.
    private func pose(_ charm: HungCharm, level: Double, time: Double, isSinging: Bool) -> Bool {
        if isSinging { return level > 0.45 }
        let period = 3 + 3 * scatter(charm.order, 3)
        return (time / period + scatter(charm.order, 4)).truncatingRemainder(dividingBy: 1) < 0.35
    }

    /// The most see-through of three fades: the one of the charms near the pointer, the one of the side it is over,
    /// and the one of the whole garland.
    func opacity(of charm: HungCharm, at center: CGPoint, look: GarlandLook) -> Double {
        let faded = min(sideFade.opacity(of: charm.spot), shortcutFade.opacity(faded: look.fadedOpacity))
        guard let pointer = look.pointer else { return faded }
        let distance = hypot(center.x - pointer.x, center.y - pointer.y) / look.size
        return min(faded, max(look.fadedOpacity, (distance - 0.5) / (Self.pointerReach - 0.5)))
    }
}
