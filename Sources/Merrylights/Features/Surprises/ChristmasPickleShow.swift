import MerryCore
import SwiftUI

/// Weihnachtsgurke: a glass pickle sneaks along the top wire of the garland and hangs itself between two charms. It
/// freezes, a magnifying glass searches right past it, and it winks and sneaks off. Most Germans have never heard of
/// the legend that the child who finds the pickle in the tree gets an extra present.
enum ChristmasPickleShow: SurpriseShow {
    static let stills = [(name: "christmas-pickle", time: 5.2), (name: "christmas-pickle-2", time: 9.1)]

    static func emblem(_ box: GraphicsContext) {
        box.ink(.line([(2, 3), (62, 3)]), 1.6)
        var pickle = box
        pickle.translateBy(x: 32, y: 3)
        pickle.scaleBy(x: 0.66, y: 0.66)
        drawPickle(Face(mood: .sneaking, gaze: 0, glint: 0, time: 0), in: pickle)
    }

    /// The pickle slides along the wire in hops, and looks around between them. Times are in seconds.
    private static let hops: [(start: Double, end: Double)] = [
        (0.3, 0.9), (1.6, 2.2), (2.8, 3.4), (9.9, 10.5), (10.9, 11.6),
    ]
    private static let lookArounds: [ClosedRange<Double>] = [0.9...1.6, 2.2...2.8, 3.4...4.1, 10.5...10.9]
    private static let freezes = 4.2
    private static let lensEnters = 4.6
    private static let lensArrives = 6.2
    private static let lensLeaves = 7.3
    private static let lensGone = 9.0
    private static let scared = 5.7
    private static let relieved = 7.9
    private static let winks = 8.8
    private static let sneaksAgain = 9.6
    private static let glints = [4.8, 6.9, 9.0]

    private static let hidden: CGFloat = 90
    private static let lensRadius: CGFloat = 78
    private static let scale: CGFloat = 1.2
    private static let salt = 4200

    /// The wire as the garland lays it out, with the two charms that the pickle hangs between.
    private struct Spot {
        let x: CGFloat
        let wire: [CGPoint]

        /// How far below the top edge the wire is at a horizontal position.
        func wireY(at x: CGFloat) -> CGFloat {
            guard let first = wire.first, let last = wire.last, wire.count > 1 else { return 6 }
            let ratio = (min(max(x, first.x), last.x) - first.x) / max(wire[1].x - first.x, 1)
            let index = min(Int(ratio), wire.count - 2)
            let (from, to) = (wire[index], wire[index + 1])
            let along = min(1, ratio - CGFloat(index))
            return from.y + (to.y - from.y) * along
        }
    }

    /// Stage coordinates run left to right. `set.x` turns them into screen coordinates when the show is mirrored.
    private static func spot(_ set: StageSet) -> Spot? {
        guard let garland = set.garland, let wire = garland.wires.first else { return nil }
        let top = garland.charms.filter(\.dangles).map(\.anchor.x).sorted()
        guard top.count > 1 else { return nil }
        let wanted = set.x(set.size.width * 0.42)
        let index = top.lastIndex { $0 <= wanted }.map { min($0, top.count - 2) } ?? 0
        return Spot(x: set.x((top[index] + top[index + 1]) / 2), wire: wire)
    }

    /// Where the pickle is after each hop: off the screen, three stops on the way in, and off the screen again.
    private static func stops(_ set: StageSet, target: CGFloat) -> [CGFloat] {
        let near = -hidden
        let far = set.size.width + hidden
        return [near] + [0.3, 0.62, 1].map { near + ($0 * (target - near)) } + [target + 0.3 * (far - target), far]
    }

    private static func position(_ set: StageSet, target: CGFloat) -> CGFloat {
        let stops = stops(set, target: target)
        var x = stops[0]
        for (index, hop) in hops.enumerated() where set.time >= hop.start {
            x = stops[index] + (stops[index + 1] - stops[index]) * set.ease(hop.start, hop.end)
        }
        return x
    }

    // MARK: Garland

    static func effects(_ set: StageSet) -> GarlandEffects {
        guard let spot = spot(set) else { return GarlandEffects() }
        let sign: Double = set.isMirrored ? 1 : -1
        var pushes: [GarlandEffects.Push] = []
        let x = set.x(position(set, target: set.x(spot.x)))
        for hop in hops where set.time > hop.end - 0.05 && set.time < hop.end + 0.25 {
            pushes.append(.init(center: CGPoint(x: x, y: 30), reach: 170, strength: 45 * sign))
        }
        let isSearching = (lensEnters...lensArrives).contains(set.time) || (lensLeaves...lensGone).contains(set.time)
        if isSearching {
            let lens = set.x(lensX(set, target: set.x(spot.x)))
            pushes.append(.init(center: CGPoint(x: lens, y: 40), reach: 260, strength: 22 * sign))
        }
        return GarlandEffects(pushes: pushes)
    }

    // MARK: Show

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        guard let spot = spot(set) else { return }
        let target = set.x(spot.x)
        var stage = context
        if set.isMirrored {
            stage.translateBy(x: set.size.width, y: 0)
            stage.scaleBy(x: -1, y: 1)
        }
        let x = position(set, target: target)
        let hanging = CGPoint(x: x, y: spot.wireY(at: set.x(x)))
        var pickle = stage
        pickle.translateBy(x: hanging.x, y: hanging.y)
        pickle.rotate(by: .radians(swing(set)))
        pickle.scaleBy(x: scale, y: scale)
        drawPickle(face(set), in: pickle)
        guard set.time > lensEnters - 0.5, set.time < lensGone + 0.5 else { return }
        drawLens(at: CGPoint(x: lensX(set, target: target), y: 92 + sin(set.time * 3) * 10), in: stage)
    }

    /// How the pickle hangs from its hook. It leans back in a hop and rocks when it stops. Frozen, it doesn't move.
    private static func swing(_ set: StageSet) -> Double {
        var angle = 0.0
        for hop in hops {
            if set.time > hop.start, set.time < hop.end {
                angle -= 0.2 * sin(set.progress(hop.start, hop.end) * .pi)
            } else if set.time >= hop.end {
                let age = set.time - hop.end
                angle += 0.13 * exp(-3.2 * age) * sin(11 * age)
            }
        }
        let isScared = set.time > scared && set.time < relieved
        return angle + (isScared ? sin(set.time * 41) * 0.018 : 0)
    }

    private static func face(_ set: StageSet) -> Face {
        let mood: Mood =
            switch set.time {
            case freezes..<scared: .frozen
            case scared..<relieved: .scared
            case relieved..<winks: .relieved
            case winks..<sneaksAgain: .winking
            default: .sneaking
            }
        let glint = glints.map { max(0, sin(set.progress($0, $0 + 0.5) * .pi)) }.max() ?? 0
        var gaze = 0.0
        if let look = lookArounds.first(where: { $0.contains(set.time) }) {
            gaze = max(-1, min(1, sin((set.time - look.lowerBound) * 6.5) * 2))
        } else if hops.contains(where: { $0.start < set.time && set.time < $0.end }) {
            gaze = -0.7
        } else if mood == .relieved {
            gaze = 0.9
        }
        return Face(mood: mood, gaze: gaze, glint: glint, time: set.time)
    }

    // MARK: Pickle

    private enum Mood { case sneaking, frozen, scared, relieved, winking }

    private struct Face {
        var mood: Mood
        /// -1 looks to the left and 1 to the right.
        var gaze: Double
        /// 0 to 1, the size of the sparkle on the glass.
        var glint: Double
        var time: Double
    }

    /// The pickle hangs from the origin, where its hook goes around the wire. It is about 95 points long.
    private static func drawPickle(_ face: Face, in context: GraphicsContext) {
        let glass = Color(hex: 0x58BE45)
        context.ink(.curve([(-5.5, 9), (-6.5, 0), (0, -5.5), (6.5, 0), (5.5, 9)]), 2.4, Paint.amber.darker(0.2))
        let body = Path.blob([
            (0, 12), (10, 16), (15, 28), (17, 44), (15, 58), (17, 72), (11, 86), (0, 94), (-11, 86), (-17, 72),
            (-15, 58), (-17, 44), (-15, 28), (-10, 16),
        ])
        context.paint(body, glass)
        for (x, y) in [(-9.0, 31.0), (10, 48), (-10, 66), (9, 76), (-3, 84), (3, 24)] {
            context.fill(.circle(x, y, 2.4), with: .color(glass.lighter(0.4).opacity(0.8)))
            context.fill(.circle(x + 0.6, y + 0.8, 1), with: .color(glass.darker(0.3)))
        }
        context.ink(.curve([(-11, 26), (-13, 44), (-11, 64)]), 3, .white.opacity(0.5))
        context.paint(.box(-7.5, 4, 15, 11, round: 3), Paint.gold, outline: 1.3)
        for x in [-2.5, 2.5] { context.ink(.line([(x, 6), (x, 13)]), 0.9, Paint.amber.darker(0.3)) }

        let eyeY: CGFloat = 40
        switch face.mood {
        case .sneaking, .relieved:
            eyes(gaze: face.gaze, size: 1, y: eyeY, in: context)
        case .frozen:
            eyes(gaze: 0, size: 0.6, y: eyeY, in: context)
        case .scared:
            context.ink(.line([(-13, eyeY - 5), (-5, eyeY), (-13, eyeY + 5)]), 2, Paint.ink)
            context.ink(.line([(13, eyeY - 5), (5, eyeY), (13, eyeY + 5)]), 2, Paint.ink)
        case .winking:
            context.ink(.curve([(-13.5, eyeY + 1), (-8.5, eyeY - 4), (-3.5, eyeY + 1)]), 2, Paint.ink)
            eyes(gaze: 0, size: 1, y: eyeY, in: context, onlyRight: true)
        }
        mouth(face, in: context)
        if face.mood == .scared {
            let drip = CGFloat((face.time * 0.8).truncatingRemainder(dividingBy: 1))
            let tear = Path.blob([(0, -5), (3.5, 1.5), (0, 5), (-3.5, 1.5)])
            context.paint(tear.offsetBy(dx: 15, dy: 28 + drip * 22), Paint.ice, outline: 1)
        }
        if face.glint > 0.01 {
            let size = 11 * face.glint
            context.fill(.star(-8, 24, outer: size, inner: size * 0.2, points: 4), with: .color(.white))
            context.fill(.star(7, 71, outer: size * 0.55, inner: size * 0.12, points: 4), with: .color(.white))
        }
    }

    private static func eyes(
        gaze: Double, size: CGFloat, y: CGFloat, in context: GraphicsContext, onlyRight: Bool = false
    ) {
        for x in [-8.5, 8.5] where !onlyRight || x > 0 {
            context.fill(.circle(x, y, 6.6), with: .color(.white))
            context.ink(.circle(x, y, 6.6), 1.4)
            context.fill(.circle(x + gaze * 2.6, y + 0.4, 3.3 * size), with: .color(Paint.ink))
            context.fill(.circle(x + gaze * 2.6 - 1, y - 1, 1 * size), with: .color(.white))
        }
    }

    private static func mouth(_ face: Face, in context: GraphicsContext) {
        switch face.mood {
        case .sneaking: context.fill(.oval(0, 62, 5, 6), with: .color(Paint.wine))
        case .frozen: context.ink(.line([(-4.5, 62), (4.5, 62)]), 1.8)
        case .scared: context.ink(.curve([(-6, 62), (-3, 59.5), (0, 62.5), (3, 59.5), (6, 62)]), 1.7)
        case .relieved: context.smile(0, 59, width: 12, depth: 5)
        case .winking:
            context.paint(.blob([(-7, 58), (0, 60), (7, 58), (4, 67), (-4, 67)]), Paint.wine, outline: 1.3)
        }
    }

    // MARK: Magnifying glass

    private static func lensX(_ set: StageSet, target: CGFloat) -> CGFloat {
        let away = lensRadius + 140
        switch set.time {
        case ..<lensArrives:
            let way = set.ease(lensEnters, lensArrives)
            return -away + (target + 14 + away) * way + sin(set.time * 5) * 14 * (1 - way)
        case ..<lensLeaves:
            // It hovers and scans a little, and finds nothing.
            return target + 14 * cos((set.time - lensArrives) * 3.3)
        default:
            let way = set.ease(lensLeaves, lensGone)
            return target + 14 + (set.size.width + away - target - 14) * way
        }
    }

    private static func drawLens(at center: CGPoint, in context: GraphicsContext) {
        let direction = CGPoint(x: cos(-1.05), y: sin(-1.05))
        let start = CGPoint(x: center.x + direction.x * lensRadius, y: center.y + direction.y * lensRadius)
        let end = CGPoint(x: start.x + direction.x * 150, y: start.y + direction.y * 150)
        context.tube(.line([(start.x, start.y), (end.x, end.y)]), 13, Paint.crust, edge: 17)
        context.paint(
            .circle(start.x + direction.x * 8, start.y + direction.y * 8, 9), Paint.gold, outline: 1.4)
        context.fill(.circle(center.x, center.y, lensRadius), with: .color(Paint.ice.opacity(0.3)))
        context.ink(.circle(center.x, center.y, lensRadius), 15)
        context.ink(.circle(center.x, center.y, lensRadius), 10, Paint.gold)
        context.ink(.circle(center.x, center.y, lensRadius - 6), 2, Paint.amber.darker(0.2))
        let arc = Path { path in
            path.addArc(
                center: center, radius: lensRadius - 15, startAngle: .degrees(195), endAngle: .degrees(255),
                clockwise: false)
        }
        context.ink(arc, 6, .white.opacity(0.65))
        context.fill(
            .circle(center.x - lensRadius * 0.42, center.y - lensRadius * 0.12, 4), with: .color(.white.opacity(0.7)))
    }
}
