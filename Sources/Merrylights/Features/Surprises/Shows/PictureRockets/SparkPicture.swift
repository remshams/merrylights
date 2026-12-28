import MerryCore
import SwiftUI

/// A picture in the sky that the sparks of one rocket draw. They fly out of the burst to their places, stay there for a
/// while, and then sink and go out one by one.
struct SparkPicture {
    /// A line of the picture. Its points are measured from the middle of the burst.
    struct Stroke {
        var points: [CGPoint]
        var color: SIMD4<Float>
        /// The radius of the sparks of a mosaic. Nil for the bright sparks of a line.
        var tile: CGFloat?
        /// Somebody eats the sparks. The first one is gone at `time`, and each of the others `pause` seconds later.
        var meal: (time: Double, pause: Double, mouth: CGPoint)?

        init(_ path: Path, sparks: Int, _ color: Color) {
            points = path.evenPoints(sparks)
            self.color = color.components
        }

        /// Dim sparks that fill `shape` like a mosaic, `step` points apart.
        init(filling shape: Path, step: CGFloat, _ color: Color) {
            points = shape.mosaic(step)
            self.color = color.components
            tile = step * 0.6
        }

        /// The sparks of the stroke that lie in the shade of a round body, in another color.
        func shaded(below y: CGFloat, _ color: Color) -> Stroke {
            var stroke = self
            stroke.points.removeAll { $0.y <= y - $0.x * $0.x / 420 }
            stroke.color = color.components
            return stroke
        }

        /// The stroke turned around the middle of the burst.
        func turned(by angle: Double) -> Stroke {
            var stroke = self
            stroke.points = points.map { $0.applying(.init(rotationAngle: angle)) }
            return stroke
        }

        /// The stroke in another size, and mirrored if wanted.
        func scaled(by scale: CGFloat, isMirrored: Bool = false) -> Stroke {
            var stroke = self
            stroke.points = points.map { CGPoint(x: $0.x * scale * (isMirrored ? -1 : 1), y: $0.y * scale) }
            stroke.tile = tile.map { $0 * scale }
            return stroke
        }
    }

    /// Seconds from the moment the picture starts to sink until its last spark is out.
    static let sinking = 1.9
    /// How long a spark is on its way into a mouth.
    private static let bite = 0.35
    /// How often a spark drips an ember, and how long that glows, in seconds.
    private static let drips = (pause: 1.6, life: 0.7)

    let strokes: [Stroke]
    /// Seconds since the start of the show.
    let bursts: Double
    let sinks: Double
    /// The size of a spark, where 1 is the common one.
    var grain: CGFloat = 1

    /// Draws the picture around `center`. `unit` is the size of a point of the strokes on the screen.
    func add(at center: CGPoint, unit: CGFloat, time: Double, to batch: inout SpriteBatch) {
        guard time > bursts, time < sinks + Self.sinking else { return }
        var number = 0
        for stroke in strokes {
            for (index, point) in stroke.points.enumerated() {
                number += 1
                var light = light(number, at: time)
                guard light > 0.01 else { continue }
                var head = place(point, number, time: time, center: center, unit: unit)
                var tail = place(point, number, time: max(bursts, time - 0.13), center: center, unit: unit)
                if let meal = stroke.meal {
                    let gone = meal.time + Double(index) * meal.pause
                    guard time < gone else { continue }
                    let way = StageSet.progress(gone - Self.bite, gone, at: time)
                    tail = tail.mixed(with: meal.mouth, by: max(0, way * way - 0.12))
                    head = head.mixed(with: meal.mouth, by: way * way)
                    // They would flash in the mouth if they were all bright there.
                    light *= 1 - 0.85 * way
                    // In from below, and not through the snout.
                    let sag = 46 * unit * sin(way * way * .pi)
                    head.y += sag
                    tail.y += sag
                }
                if let tile = stroke.tile {
                    var shine = stroke.color
                    shine.w = Float(0.88 * light)
                    // They come out of the burst as small as all sparks.
                    let size = tile * (0.3 + 0.7 * StageSet.ease(bursts, bursts + 0.6, at: time))
                    batch.sprites.append(.disc(at: head, radius: size * unit, color: shine))
                    continue
                }
                addSpark(from: tail, to: head, color: stroke.color, light: light, unit: unit * grain, to: &batch)
                addDrip(
                    number, from: head, color: stroke.color, light: light, unit: unit * grain, time: time, to: &batch)
            }
        }
    }

    private func addSpark(
        from tail: CGPoint, to head: CGPoint, color: SIMD4<Float>, light: Double, unit: CGFloat,
        to batch: inout SpriteBatch
    ) {
        var shine = color
        // The hot middle of a spark, in a lighter shade of its color.
        var core = color + (SIMD4(1, 1, 1, 1) - color) * 0.55
        shine.w = Float(light)
        core.w = Float(light * 0.9)
        if hypot(head.x - tail.x, head.y - tail.y) > 2 * unit {
            batch.sprites.append(
                .streak(
                    from: tail, through: tail.mixed(with: head, by: 0.5), to: head, thickness: 2.8 * unit,
                    color: color, opacity: light * 0.8))
        }
        batch.sprites += [
            .glow(at: head, radius: 13 * unit, color: color, strength: 0.55 * light),
            .disc(at: head, radius: 3.7 * unit, color: shine), .disc(at: head, radius: 1.4 * unit, color: core),
        ]
    }

    /// The embers that fall from a picture while it hangs in the air.
    private func addDrip(
        _ number: Int, from spark: CGPoint, color: SIMD4<Float>, light: Double, unit: CGFloat, time: Double,
        to batch: inout SpriteBatch
    ) {
        guard time > bursts + 0.8, time < sinks else { return }
        let age = (time + scatter(number, 746) * Self.drips.pause).truncatingRemainder(dividingBy: Self.drips.pause)
        guard age < Self.drips.life else { return }
        let way = age / Self.drips.life
        let fall = (4 + 40 * way * way) * unit
        batch.sprites.append(
            .streak(
                from: CGPoint(x: spark.x, y: spark.y + fall * 0.4),
                through: CGPoint(x: spark.x, y: spark.y + fall * 0.7), to: CGPoint(x: spark.x, y: spark.y + fall),
                thickness: 1.6 * unit, color: color, opacity: 0.7 * light * (1 - way)))
    }

    /// Softly in, so that it isn't a white flash. The sparks go out one after the other.
    private func light(_ number: Int, at time: Double) -> Double {
        let last = sinks + 0.5 + (Self.sinking - 1.3) * scatter(number, 742)
        let glimmer = 0.9 + 0.1 * sin(time * 4 + Double(number) * 2.4)
        return StageSet.ease(bursts, bursts + 0.3, at: time) * (1 - StageSet.ease(last, last + 0.8, at: time)) * glimmer
    }

    /// How far the sparks are on their way to their places. They shoot a little too far first.
    private func settled(_ time: Double) -> Double {
        let age = time - bursts
        return 1 - exp(-6 * age) * cos(6.5 * age)
    }

    private func place(_ point: CGPoint, _ number: Int, time: Double, center: CGPoint, unit: CGFloat) -> CGPoint {
        let out = settled(time)
        let loose = max(0, time - sinks - 0.35 * scatter(number, 743))
        return CGPoint(
            x: center.x + (point.x * out + (scatter(number, 744) - 0.5) * 34 * loose) * unit,
            y: center.y + (point.y * out + (24 + 26 * scatter(number, 745)) * loose * loose + 14 * loose) * unit)
    }
}

extension Path {
    /// A heart that is about 200 points wide at size 1.
    static func heart(at center: CGPoint, size: CGFloat) -> Path {
        Path { path in
            for side in [1.0, -1] {
                path.move(to: CGPoint(x: 0, y: -50))
                path.addCurve(
                    to: CGPoint(x: side * 100, y: -45), control1: CGPoint(x: side * 18, y: -102),
                    control2: CGPoint(x: side * 100, y: -108))
                path.addCurve(
                    to: CGPoint(x: 0, y: 100), control1: CGPoint(x: side * 100, y: 12),
                    control2: CGPoint(x: side * 38, y: 52))
            }
        }
        .applying(.init(translationX: center.x, y: center.y).scaledBy(x: size, y: size))
    }

    /// The outline of a line that is `width` wide, without the parts where it crosses itself.
    func outlined(width: CGFloat) -> Path {
        Path(strokedPath(StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)).cgPath.normalized())
    }

    /// Points in rows inside of the path, each row half a step beside the last one.
    fileprivate func mosaic(_ step: CGFloat) -> [CGPoint] {
        let box = boundingRect
        return (0...Int(box.height / (step * 0.87))).flatMap { row in
            (0...Int(box.width / step)).compactMap { column in
                let point = CGPoint(
                    x: box.minX + (CGFloat(column) + (row.isMultiple(of: 2) ? 0.25 : 0.75)) * step,
                    y: box.minY + (CGFloat(row) + 0.5) * step * 0.87)
                return contains(point) ? point : nil
            }
        }
    }

    /// Points at even steps along the lines of the path.
    func evenPoints(_ count: Int) -> [CGPoint] {
        var pieces: [(from: CGPoint, to: CGPoint, start: CGFloat)] = []
        var length: CGFloat = 0
        var (first, last) = (CGPoint.zero, CGPoint.zero)
        func add(_ point: CGPoint) {
            pieces.append((last, point, length))
            length += hypot(point.x - last.x, point.y - last.y)
            last = point
        }
        Path(cgPath.flattened(threshold: 0.4)).forEach { element in
            switch element {
            case .move(let point): (first, last) = (point, point)
            case .line(let point): add(point)
            case .closeSubpath: add(first)
            case .quadCurve, .curve: break
            }
        }
        guard length > 0 else { return [] }
        var piece = 0
        return (0..<count).map { index in
            let distance = length * (CGFloat(index) + 0.5) / CGFloat(count)
            while piece + 1 < pieces.count, pieces[piece + 1].start <= distance { piece += 1 }
            let (from, to, start) = pieces[piece]
            return from.mixed(with: to, by: (distance - start) / max(hypot(to.x - from.x, to.y - from.y), 0.001))
        }
    }
}
