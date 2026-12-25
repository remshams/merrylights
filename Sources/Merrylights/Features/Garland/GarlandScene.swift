import MerryCore
import SwiftUI

/// Everything a frame of the garland depends on.
struct GarlandLook: Equatable {
    var garland: Garland
    var size: Double
    var isRetro = false
    var twinkle = Twinkle()
    var notes: [SungNote]?
    /// What every light wants, or nil while each one follows the twinkle. Characters keep their pose, which changes only
    /// every few seconds. See `Season.takeover`.
    var takeover: LightSignal?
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
    /// The charm that goes dark on its own, counted as `HungCharm.order`.
    var brokenOrder: Int?
    /// The power that this charm gets, instead of the others' `power`. Only fade it too.
    var brokenPower = 0.0
    var pushes: [Push] = []

    /// How much of the light that the show took is back, from 0 to 1.
    var recovery = 0.0

    func power(of charm: HungCharm) -> Double {
        let left = charm.order == brokenOrder ? brokenPower : power
        return left + (1 - left) * recovery
    }
}

/// How a charm shows that it is lit.
private enum Lamp {
    /// It glows as strong as its light.
    case glows
    /// A retro bulb is on or off, with the lit icon on top of the dark one.
    case blinks
    /// A charm without a glow is on or off, with a picture for each.
    case switches
    /// A character that changes its pose.
    case poses
    /// The user's own picture, which only gets a little darker.
    case dims
}

/// What one hung charm is put together from, worked out once per layout.
private struct CharmParts {
    var lamp = Lamp.dims
    /// Numbers in the sprite sheet. Nil when the picture is missing.
    var dark: Int?
    var lit: Int?
    var glow: SIMD4<Float>?
    /// The way from the middle of the charm to its light, and how far the light reaches.
    var glowOffset = CGPoint.zero
    var glowReach: CGFloat = 0
}

/// How one charm hangs in this frame.
struct CharmPose {
    fileprivate var swing = Swing()
    /// Its middle as it swings.
    fileprivate var center = CGPoint.zero
    /// What the fades leave of it.
    fileprivate(set) var opacity = 1.0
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
    /// One per charm, in the order of the layout.
    private(set) var poses: [CharmPose] = []
    /// What shows of the light of each charm, with its fades, in the order of the layout.
    private(set) var lights: [FlashLimit] = []
    private var sideFade = SideFade()
    private var lastPointer: CGPoint?
    private var shortcutFade = ShortcutFade()

    init(sprites: CharmSprites) { self.sprites = sprites }

    /// True while the pointer or a surprise has set a charm swinging.
    var isSwinging: Bool { poses.contains { abs($0.swing.angle) > Self.calmAngle } }

    /// Moves the charms and their lights to `date`. Call it once per frame before `add`. It takes a date and no seconds,
    /// because the lights need the clock of `Twinkle.setTempo`, and a scene can have one of its own.
    func advance(by seconds: Double, to date: Date, look: GarlandLook, size: CGSize) {
        let time = date.timeIntervalSinceReferenceDate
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
            var pose = poses[index]
            if charm.dangles {
                swing(&pose.swing, index, charm, by: seconds, time: time, pointerSpeed: pointerSpeed, look: look)
            } else {
                // Another garland can have a corner charm in the place of a hanging one.
                pose.swing = Swing()
            }
            pose.center = charm.center(size: look.size, swing: pose.swing.angle)
            pose.opacity = opacity(of: charm, at: pose.center, look: look)
            poses[index] = pose
            // The fades come before the limit too, because a light that comes back is a flash like any other.
            let signal = signal(for: charm, parts[index].lamp, time: time, look: look).dimmed(to: pose.opacity)
            lights[index].follow(signal, after: seconds)
        }
    }

    private func swing(
        _ swing: inout Swing, _ index: Int, _ charm: HungCharm, by seconds: Double, time: Double, pointerSpeed: Double?,
        look: GarlandLook
    ) {
        let center = charm.center(size: look.size)
        if let pointer = look.pointer, let pointerSpeed, abs(pointerSpeed) > 20,
            hypot(center.x - pointer.x, center.y - pointer.y) < look.size
        {
            // The pointer drags a charm along: moving right swings it right, which is a negative angle.
            swing.push(-min(max(pointerSpeed / 130, -5), 5))
        }
        for push in look.effects.pushes {
            let distance = hypot(center.x - push.center.x, center.y - push.center.y)
            guard distance < push.reach else { continue }
            swing.push(push.strength * seconds * (1 - distance / push.reach))
        }
        let breeze =
            look.wind * (0.6 + 0.4 * sin(time * 0.7 + Double(index) * 0.35)) + sin(time * 1.1 + Double(index)) * 0.5
        swing.advance(by: seconds, wind: -breeze)
    }

    /// What the garland wants from a light, before its fades.
    private func signal(for charm: HungCharm, _ lamp: Lamp, time: Double, look: GarlandLook) -> LightSignal {
        if lamp == .poses, look.notes == nil { return LightSignal(isPosing(charm, time: time) ? 1 : 0) }
        let wanted =
            look.takeover
            ?? look.twinkle.signal(
                order: charm.order, of: parts.count, variant: charm.variant, at: time, notes: look.notes)
        let signal = wanted.dimmed(to: look.effects.power(of: charm))
        switch lamp {
        case .glows, .dims: return signal
        case .blinks, .switches: return signal.switched(above: 0.5)
        // Characters dance to the music.
        case .poses: return signal.switched(above: 0.45)
        }
    }

    /// Without music, characters change their pose every few seconds.
    private func isPosing(_ charm: HungCharm, time: Double) -> Bool {
        let period = 3 + 3 * scatter(charm.order, 3)
        return (time / period + scatter(charm.order, 4)).truncatingRemainder(dividingBy: 1) < 0.35
    }

    private func updatedLayout(_ look: GarlandLook, size: CGSize) -> GarlandLayout {
        let wanted = (look.garland, size, look.size, look.isRetro)
        if let layout, let laidOut, laidOut == wanted { return layout }
        let layout = GarlandLayout(garland: look.garland, size: size, charmSize: look.size)
        lights = layout.charms.map(light)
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
        if poses.count != layout.charms.count { poses = Array(repeating: CharmPose(), count: layout.charms.count) }
        return layout
    }

    /// A light goes on with the flashes of the one that hung nearest to its place. The size slider and another garland
    /// change how many charms hang, and then the same corner has another place in the order.
    private func light(for charm: HungCharm) -> FlashLimit {
        func distance(_ index: Int) -> CGFloat {
            guard let old = layout?.charms[index].anchor else { return .infinity }
            return hypot(old.x - charm.anchor.x, old.y - charm.anchor.y)
        }
        return lights.indices.min { distance($0) < distance($1) }.map { lights[$0] } ?? FlashLimit()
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
            let glow = CharmArt.glow(kind, variant: charm.variant)?.components
            return CharmParts(
                lamp: kind.changesPose ? .poses : glow == nil ? .switches : look.isRetro ? .blinks : .glows,
                dark: slice(charm, isLit: false), lit: slice(charm, isLit: true),
                glow: glow,
                glowOffset: CGPoint(x: (place.x - 32) / 64 * look.size, y: (place.y - 32) / 64 * look.size),
                glowReach: look.size * (kind == .fairyLight || kind == .reindeer ? 0.75 : 1.15))
        }
        sheet = SpriteSheet(images, isPixelated: look.isRetro)
    }

    /// Adds the cable, the charms and their light to a frame.
    func add(to batch: inout SpriteBatch, look: GarlandLook) {
        guard let layout else { return }
        batch.sheet = sheet
        batch.sprites += wires
        for (index, charm) in layout.charms.enumerated() {
            add(charm, parts[index], poses[index], light: lights[index].brightness, size: look.size, to: &batch)
        }
    }

    private func add(
        _ charm: HungCharm, _ parts: CharmParts, _ pose: CharmPose, light: Double, size: Double,
        to batch: inout SpriteBatch
    ) {
        let (center, opacity) = (pose.center, pose.opacity)
        let angle = charm.isUpright ? pose.swing.angle : charm.hangAngle + pose.swing.angle
        let frame = CGRect.square(around: center, side: size * CharmSprite.room)

        func image(_ slice: Int?, opacity: Double) {
            guard let slice, opacity > 0.01 else { return }
            batch.sprites.append(.image(slice, in: frame, opacity: opacity).turned(by: angle, around: center))
        }
        func glow(_ strength: Double) {
            guard let color = parts.glow, strength > 0.01 else { return }
            let point = CGPoint(x: center.x + parts.glowOffset.x, y: center.y + parts.glowOffset.y)
            batch.sprites.append(
                .glow(at: point, radius: parts.glowReach, color: color, strength: strength * 0.85)
                    .turned(by: angle, around: center))
        }

        // Together with the lit picture on top of it, the charm is as opaque as the fades leave it.
        let opacityUnderTheLitPicture = light < 1 ? (opacity - light) / (1 - light) : 0
        // Draw `light` as it is and don't ask whether it is on. The limit counted what it saw, and the answer would
        // flip while a fade moves the opacity.
        switch parts.lamp {
        case .dims:
            image(parts.lit, opacity: 0.8 * opacity + 0.2 * light)
        case .glows:
            image(parts.dark, opacity: opacity)
            image(parts.lit, opacity: light)
            glow(light)
        case .blinks:
            image(parts.dark, opacity: opacity)
            image(parts.lit, opacity: light)
        case .switches:
            image(parts.dark, opacity: opacityUnderTheLitPicture)
            image(parts.lit, opacity: light)
        case .poses:
            glow(0.7 * light)
            image(parts.dark, opacity: opacityUnderTheLitPicture)
            image(parts.lit, opacity: light)
        }
    }

    /// The most see-through of three fades: the one of the charms near the pointer, the one of the side it is over,
    /// and the one of the whole garland.
    private func opacity(of charm: HungCharm, at center: CGPoint, look: GarlandLook) -> Double {
        let faded = min(sideFade.opacity(of: charm.spot), shortcutFade.opacity(faded: look.fadedOpacity))
        guard let pointer = look.pointer else { return faded }
        let distance = hypot(center.x - pointer.x, center.y - pointer.y) / look.size
        return min(faded, max(look.fadedOpacity, (distance - 0.5) / (Self.pointerReach - 0.5)))
    }
}
