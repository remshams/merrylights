import SwiftUI

/// Steps, turns and limbs for figures on two legs.
enum Gait {
    /// Where a step has the feet after `way`, so that they never slide. The heights are above the ground, as negative
    /// numbers. `stance` is how far each foot is from the middle when the figure stands, which it does while `amount`
    /// is 0.
    fileprivate static func feet(after way: CGFloat, stride: CGFloat, lift: CGFloat, stance: CGFloat, amount: CGFloat)
        -> (near: CGPoint, far: CGPoint)
    {
        let steps = Double(way / (4 * stride))
        func foot(_ cycle: Double, stance: CGFloat) -> CGPoint {
            let part = cycle - cycle.rounded(.down)
            let swing = max(0, part - 0.5) * 2
            let x = part < 0.5 ? stride * (1 - 4 * part) : stride * (2 * swing * swing * (3 - 2 * swing) - 1)
            return CGPoint(x: stance + (x - stance) * amount, y: -lift * sin(.pi * swing) * amount)
        }
        return (foot(steps, stance: stance), foot(steps + 0.5, stance: -stance))
    }

    /// How wide a figure looks that turns around on the spot. `way` goes from 0 to 1.
    static func width(turning way: Double) -> CGFloat { max(0.78, abs(1 - 2 * way)) }

    /// The knee or the elbow between two points.
    static func joint(_ from: CGPoint, _ to: CGPoint, half: CGFloat, bend: CGFloat) -> CGPoint {
        let (x, y) = (to.x - from.x, to.y - from.y)
        let length = max(1, hypot(x, y))
        let out = sqrt(max(0, half * half - length * length / 4)) * bend / length
        return CGPoint(x: (from.x + to.x) / 2 + y * out, y: (from.y + to.y) / 2 - x * out)
    }

    static func limb(_ from: CGPoint, _ joint: CGPoint, _ to: CGPoint) -> Path {
        Path { path in
            path.move(to: from)
            path.addLine(to: from.mixed(with: joint, by: 0.72))
            path.addQuadCurve(to: joint.mixed(with: to, by: 0.28), control: joint)
            path.addLine(to: to)
        }
    }
}

/// The pose of a figure on two legs. It is drawn looking to the right. Hands and feet are relative to its hip, before
/// `lean` and `angle` turn them.
protocol Biped {
    /// How long a leg is.
    static var leg: CGFloat { get }
    /// How far each foot is from the middle when the figure stands.
    static var stance: CGFloat { get }

    /// The ground below its hip.
    var place: CGPoint { get }
    var isLeft: Bool { get }
    /// The height of its hip above the ground.
    var hip: CGFloat { get set }
    /// Turns all of it around the hip.
    var angle: Double { get }
    /// Bends it forward at the hip.
    var lean: Double { get }
    var nearFoot: CGPoint { get set }
    var farFoot: CGPoint { get set }
}

extension Biped {
    /// Where a point of its upper body is on the stage.
    func onStage(_ point: CGPoint) -> CGPoint {
        let turn = angle + lean
        let x = point.x * cos(turn) - point.y * sin(turn)
        let y = point.x * sin(turn) + point.y * cos(turn)
        return CGPoint(x: place.x + (isLeft ? -x : x), y: place.y - hip + y)
    }

    /// The figure's own places, for its legs and for its upper body. `onStage` does the same for a point.
    func halves(of stage: GraphicsContext) -> (body: GraphicsContext, top: GraphicsContext) {
        var body = stage
        body.translateBy(x: place.x, y: place.y - hip)
        body.scaleBy(x: isLeft ? -1 : 1, y: 1)
        body.rotate(by: .radians(angle))
        var top = body
        top.rotate(by: .radians(lean))
        return (body, top)
    }

    /// Puts the feet where a step has them after the way it has come. `amount` is 0 when it stands.
    mutating func walk(stride: CGFloat, lift: CGFloat, amount: CGFloat = 1) {
        let (near, far) = Gait.feet(
            after: isLeft ? -place.x : place.x, stride: stride, lift: lift, stance: Self.stance, amount: amount)
        let grounded = near.y == 0 ? near.x : far.x
        hip = min(hip, sqrt(Self.leg * Self.leg - grounded * grounded))
        nearFoot = CGPoint(x: near.x, y: hip + near.y)
        farFoot = CGPoint(x: far.x, y: hip + far.y)
    }
}

extension GraphicsContext {
    /// Draws a figure that turns around `x`, see `Gait.width`.
    func turning(around x: CGFloat, way: Double) -> GraphicsContext {
        var figure = self
        figure.translateBy(x: x, y: 0)
        figure.scaleBy(x: Gait.width(turning: way), y: 1)
        figure.translateBy(x: -x, y: 0)
        return figure
    }
}
