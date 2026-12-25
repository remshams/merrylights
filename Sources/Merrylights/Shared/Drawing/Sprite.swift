import CoreGraphics
import Foundation

/// One rectangle with something in it. `SpriteShader` takes its fields from here.
struct Sprite: Equatable {
    /// The shader gets this list too, see `SpriteShader`.
    enum Kind: UInt32, CaseIterable {
        case disc, flake, image, glow, wire, drift, driftCorner, ray, sparkle, streak, line
    }

    /// The middle and half of the size, in points from the top left of the screen.
    private var center: SIMD2<Float>
    private var halfSize: SIMD2<Float>
    /// Cosine and sine of the rotation.
    private var axis = SIMD2<Float>(1, 0)
    /// Numbers that mean something else for each kind.
    private var data = SIMD2<Float>()
    /// The last number is the opacity.
    private(set) var color: SIMD4<Float>
    private let kind: UInt32
    /// The number of an image on the sheet, the second color of a ray, or two halves for a corner or a streak.
    private var slice: UInt32 = 0

    private init(_ kind: Kind, in frame: CGRect, color: SIMD4<Float> = SIMD4()) {
        self.kind = kind.rawValue
        center = SIMD2(Float(frame.midX), Float(frame.midY))
        halfSize = SIMD2(Float(frame.width), Float(frame.height)) / 2
        self.color = color
    }

    private init(_ kind: Kind, around center: CGPoint, reach: CGFloat, color: SIMD4<Float>) {
        self.kind = kind.rawValue
        self.center = SIMD2(center)
        halfSize = SIMD2(repeating: Float(reach))
        self.color = color
    }

    /// Turns the sprite around a point that may lie outside its middle.
    func turned(by angle: Double, around point: CGPoint) -> Sprite {
        var sprite = self
        let (cosine, sine) = (Float(cos(angle)), Float(sin(angle)))
        let arm = center - SIMD2(point)
        sprite.center = SIMD2(point) + SIMD2(arm.x * cosine - arm.y * sine, arm.x * sine + arm.y * cosine)
        sprite.axis = SIMD2(cosine, sine)
        return sprite
    }

    /// The sprite with `opacity` times its own opacity. Only for kinds that keep one in `color`, which snow on a ledge
    /// doesn't.
    func faded(to opacity: Double) -> Sprite {
        var sprite = self
        sprite.color.w *= Float(opacity)
        return sprite
    }

    /// A picture from the batch's sheet. `shown` cuts off its right side, where 1 shows all of it.
    static func image(_ slice: Int, in frame: CGRect, opacity: Double = 1, shown: Double = 1) -> Sprite {
        var sprite = Sprite(.image, in: frame, color: SIMD4(0, 0, 0, Float(opacity)))
        sprite.slice = UInt32(slice)
        sprite.data.x = Float(shown)
        return sprite
    }

    static func disc(at center: CGPoint, radius: CGFloat, color: SIMD4<Float>) -> Sprite {
        // Half a point more leaves room for the soft edge.
        var sprite = Sprite(.disc, around: center, reach: radius + 0.5, color: color)
        sprite.data.x = Float(radius)
        return sprite
    }

    static func flake(at center: CGPoint, radius: CGFloat, opacity: Double) -> Sprite {
        var sprite = Sprite(.flake, around: center, reach: radius + 1, color: SIMD4(1, 1, 1, Float(opacity)))
        sprite.data.x = Float(radius)
        return sprite
    }

    /// A star with four long points.
    static func sparkle(at center: CGPoint, outer: CGFloat, inner: CGFloat, color: SIMD4<Float>) -> Sprite {
        var sprite = Sprite(.sparkle, around: center, reach: outer + 0.5, color: color)
        sprite.data = SIMD2(Float(outer), Float(inner))
        return sprite
    }

    /// A soft round light that brightens what is behind it, like `GraphicsContext.glow`.
    static func glow(at center: CGPoint, radius: CGFloat, color: SIMD4<Float>, strength: Double) -> Sprite {
        var sprite = Sprite(.glow, around: center, reach: radius, color: color)
        sprite.color.w = Float(strength)
        return sprite
    }

    /// The light around a streak reaches this many times its thickness. The shader takes it from here.
    static let streakGlow: CGFloat = 5

    /// A spark with the trail behind it, which bends through `middle` and gets thinner and darker toward `tail`. The
    /// trail may turn around on its way, so the ends can be close together with the middle far off.
    static func streak(
        from tail: CGPoint, through middle: CGPoint, to head: CGPoint, thickness: CGFloat, color: SIMD4<Float>,
        opacity: Double
    ) -> Sprite {
        let x = Float(head.x - tail.x)
        let y = Float(head.y - tail.y)
        let distance = (x * x + y * y).squareRoot()
        let length = max(distance, 0.01)
        let center = CGPoint(x: (tail.x + head.x) / 2, y: (tail.y + head.y) / 2)
        // The point that pulls the curve through `middle`, along the line from tail to head and across it.
        let right = Float(middle.x - center.x) * 2
        let down = Float(middle.y - center.y) * 2
        let along = (right * x + down * y) / length
        let across = (down * x - right * y) / length
        let glow = Float(thickness * streakGlow)
        var sprite = Sprite(.streak, around: center, reach: 0, color: color)
        // Along the line the curve can swing past its ends, but never farther than halfway to the pull.
        sprite.halfSize = SIMD2(max(length / 2, length / 4 + abs(along) / 2) + glow, abs(across) / 2 + glow)
        // A burst has more than a hundred streaks, and this costs less than `turned`, which needs their angle.
        if distance > 0 { sprite.axis = SIMD2(x / distance, y / distance) }
        sprite.color.w = Float(opacity)
        sprite.data = SIMD2(along, across)
        sprite.slice = UInt32(Float16(length / 2).bitPattern) | UInt32(Float16(thickness).bitPattern) << 16
        return sprite
    }

    /// A strip of northern lights that glows in `color` near its lower end and fades into `top`, as 0xRRGGBB.
    static func ray(in frame: CGRect, color: SIMD4<Float>, top: UInt32, strength: Double) -> Sprite {
        var sprite = Sprite(.ray, in: frame, color: color)
        sprite.color.w = Float(strength)
        sprite.slice = top
        return sprite
    }

    /// One straight piece of cable. `distance` is the length of the cable before it, which keeps the twist regular.
    static func wire(from start: CGPoint, to end: CGPoint, distance: CGFloat, isRetro: Bool) -> Sprite {
        let length = hypot(end.x - start.x, end.y - start.y)
        var sprite = Sprite(.wire, in: CGRect(x: start.x, y: start.y - 2.6, width: length, height: 5.2))
        sprite.data = SIMD2(Float(distance + length / 2), isRetro ? 1 : 0)
        return sprite.turned(by: atan2(end.y - start.y, end.x - start.x), around: start)
    }

    /// A straight line with round ends.
    static func line(from start: CGPoint, to end: CGPoint, width: CGFloat, color: SIMD4<Float>) -> Sprite {
        // Half a point more leaves room for the soft edge.
        let reach = width / 2 + 0.5
        let length = hypot(end.x - start.x, end.y - start.y)
        let frame = CGRect(x: start.x, y: start.y, width: length, height: 0).insetBy(dx: -reach, dy: -reach)
        var sprite = Sprite(.line, in: frame, color: color)
        sprite.data = SIMD2(Float(length / 2), Float(width / 2))
        return sprite.turned(by: atan2(end.y - start.y, end.x - start.x), around: start)
    }

    /// The room that the rim of settled snow needs above it.
    static let driftRim: CGFloat = 2

    /// A piece of settled snow on a ledge at `y`. Its surface bends from `heights.0` to `heights.2`, pulled toward
    /// `heights.1`. `top` is the highest snow on the ledge, where the shading starts.
    static func drift(
        from left: CGFloat, to right: CGFloat, y: CGFloat, heights: (CGFloat, CGFloat, CGFloat), top: CGFloat
    ) -> Sprite {
        let highest = max(heights.0, heights.1, heights.2) + driftRim
        let lowest: CGFloat = -2.5
        var sprite = Sprite(
            .drift, in: CGRect(x: left, y: y - highest, width: right - left, height: highest - lowest),
            color: SIMD4(Float(heights.0), Float(heights.1), Float(heights.2), 0))
        sprite.data = SIMD2(Float(highest + lowest) / 2, Float(top))
        return sprite
    }

    /// The settled snow around a window's round corner, which bends around `center`. `heights` are at equal steps from
    /// the side of the window to the level part of the edge. The snow ends `steepest` radians down from there. `reach` is
    /// what to draw, all on one side of `center`.
    static func driftCorner(
        around center: CGPoint, radius: CGFloat, steepest: CGFloat, reach: ClosedRange<CGFloat>, heights: SIMD4<Float>,
        top: CGFloat
    ) -> Sprite {
        let height = radius + CGFloat(heights.max()) + driftRim
        let frame = CGRect(
            x: reach.lowerBound, y: center.y - height, width: reach.upperBound - reach.lowerBound, height: height)
        var sprite = Sprite(.driftCorner, in: frame, color: heights)
        sprite.data = SIMD2(Float(frame.midX - center.x), Float(top))
        sprite.slice = UInt32(Float16(radius).bitPattern) | UInt32(Float16(steepest).bitPattern) << 16
        return sprite
    }
}

extension SIMD2<Float> {
    fileprivate init(_ point: CGPoint) { self.init(Float(point.x), Float(point.y)) }
}

extension CGRect {
    static func square(around center: CGPoint, side: CGFloat) -> CGRect {
        CGRect(x: center.x - side / 2, y: center.y - side / 2, width: side, height: side)
    }
}
