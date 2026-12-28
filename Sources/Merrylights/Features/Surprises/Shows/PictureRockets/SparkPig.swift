import SwiftUI

/// The lucky pig as a line drawing in the sky. It looks to the left, and its middle is at zero.
struct SparkPig {
    enum Eye { case open, wide, happy, inLove }

    /// Where its mouth is.
    static let mouth = CGPoint(x: -98, y: 42)

    static let eye = CGPoint(x: -88, y: -27)

    var eye = Eye.open
    /// How far the mouth is open, from 0 to 1.
    var bite = 0.0
    /// Grows while the pig trots.
    var stride: Double?
    /// Swings between -1 and 1.
    var wag = 0.0
    /// How full its cheek is, from 0 to 1.
    var cheek = 0.0

    /// How much it is startled, from 0 to 1. Its mouth gets round and its ears drop.
    var shock = 0.0

    static let skin = Color(hex: 0xFF6FA5)
    private static let belly = Color(hex: 0xFFA9C8)
    private static let dark = Color(hex: 0xD93A78)
    static let plum = Color(hex: 0xB3166F)

    /// What is inside of its lines. Only once, because it is the same in all frames.
    private static let filling: [SparkPicture.Stroke] = {
        let body = SparkPicture.Stroke(
            filling: .curve([
                (-62, -66), (-20, -74), (36, -78), (88, -62), (116, -22), (114, 26), (88, 56), (36, 66), (-20, 66),
                (-60, 60), (-88, 46), (-108, 30), (-122, 20), (-120, -20), (-112, -46), (-96, -62), (-62, -66),
            ]), step: 8, belly)
        let snout = SparkPicture.Stroke(
            filling: .blob([(-128, -31), (-144, -27), (-150, -5), (-144, 16), (-128, 19), (-119, -6)]), step: 7, skin)
        return [body, body.shaded(below: 46, Color(hex: 0xFF8DB6)), snout]
    }()

    /// The upper lip and the lower jaw, from the snout to the corner of the mouth. The jaw drops for a bite, and a
    /// startled pig says "oh".
    private var lip: [CGPoint] {
        if shock > 0.5 { return Self.oh.map { CGPoint(x: $0.x, y: 45 - $0.y) } }
        return [CGPoint(x: -122, y: 24), CGPoint(x: -102, y: 29), CGPoint(x: -76, y: 16)]
    }
    private var jawLine: [CGPoint] {
        if shock > 0.5 { return Self.oh.map { CGPoint(x: $0.x, y: 45 + $0.y) } }
        return [CGPoint(x: -114, y: 27 + 38 * bite), CGPoint(x: -92, y: 32 + 50 * bite), CGPoint(x: -76, y: 16)]
    }

    /// One half of a round mouth.
    private static let oh = [(-116, 0), (-112, 10), (-101, 15), (-90, 10), (-86, 0)].map { CGPoint(x: $0.0, y: $0.1) }

    private static func line(_ points: [CGPoint]) -> Path { .curve(points.map { ($0.x, $0.y) }) }

    /// Lines side by side from the upper lip to the lower jaw, which fill the open mouth.
    var throat: [(top: CGPoint, bottom: CGPoint)] {
        guard bite > 0.05 || shock > 0.5 else { return [] }
        let (upper, lower) = (Self.line(lip).evenPoints(12), Self.line(jawLine).evenPoints(12))
        return Array(zip(upper, lower)).map { (top: $0, bottom: $1) }
    }

    var strokes: [SparkPicture.Stroke] {
        let jaw = 50 * max(bite, 0.4 * shock)
        let near = Path.curve([
            (-90, -62), (-88 + 34 * shock, -106 + 6 * wag + 12 * shock),
            (-58 + 32 * shock, -90 + 6 * wag + 26 * shock), (-46, -66),
        ])
        let body: [SparkPicture.Stroke] =
            Self.filling + [
                // From the forehead over the back and the belly to the chin.
                .init(
                    .curve([
                        (-62, -66), (-20, -74), (36, -78), (88, -62), (116, -22), (114, 26), (88, 56), (36, 66),
                        (-20, 66),
                        (-60, 60 + jaw * 0.2), (-86, 48 + jaw * 0.8), (-114, 34 + jaw),
                    ]), sparks: 66, Self.skin),
                .init(.curve([(-96, -62), (-112, -46), (-124, -28)]), sparks: 6, Self.skin),
                .init(
                    .blob([(-128, -32), (-144, -28), (-151, -5), (-145, 17), (-128, 20), (-119, -6)]), sparks: 19,
                    Self.dark),
                .init(.line([(-140, -10), (-139, 2)]), sparks: 2, Self.plum),
                .init(.line([(-130, -10), (-129, 2)]), sparks: 2, Self.plum),
                // The near ear, and the tip of the far one. They flop while it trots.
                .init(filling: near, step: 7, Self.skin), .init(near, sparks: 14, Self.dark),
                .init(
                    .curve([(-100, -58), (-116, -94 + 5 * wag), (-94, -90 + 5 * wag)]), sparks: 8, Self.skin),
                // The mouth: the upper lip, its corner and the lower jaw.
                .init(Self.line(lip), sparks: 9, Self.plum), .init(Self.line(jawLine), sparks: 9, Self.plum),
                .init(.circle(-62, 12, 9 + 11 * cheek), sparks: 9 + Int(5 * cheek), Self.dark),
                .init(
                    .curve([
                        (117, -16), (134, -12), (150, -24 - 4 * wag), (148, -44 - 6 * wag), (130, -48 - 6 * wag),
                        (126, -32), (142, -22), (166, -34 + 7 * wag),
                    ]), sparks: 19, Self.skin),
            ]
        // One end of a worried brow is up.
        let brow = SparkPicture.Stroke(.curve([(-114, -68), (-94, -62), (-72, -46)]), sparks: 9, Self.plum)
        return body + (0..<4).flatMap(leg) + [eyeStroke] + (shock > 0.5 ? [brow] : [])
    }

    /// The outer legs are the near ones. Each has a hoof.
    private func leg(_ index: Int) -> [SparkPicture.Stroke] {
        let hip = [-56.0, -18, 48, 88][index]
        let phase = stride.map { $0 + [0, .pi, .pi, 0][index] }
        let foot = hip + 11 * (phase.map { sin($0) } ?? 0)
        let isNear = index == 0 || index == 3
        let floor = (isNear ? 108.0 : 98) - 9 * max(0, phase.map { cos($0) } ?? 0)
        let hoof = floor - 13
        let shape = Path.polygon([(hip - 12, 62), (foot - 11, floor), (foot + 11, floor), (hip + 12, 62)])
        return [
            .init(filling: shape, step: 7, isNear ? Self.belly : Self.skin),
            .init(.line([(hip - 12, 68), (foot - 11, hoof)]), sparks: 3, Self.skin),
            .init(.line([(hip + 12, 68), (foot + 11, hoof)]), sparks: 3, Self.skin),
            .init(
                .line([(foot - 12, hoof), (foot - 12, floor), (foot + 12, floor), (foot + 12, hoof)]),
                sparks: isNear ? 7 : 5, Self.plum),
        ]
    }

    private var eyeStroke: SparkPicture.Stroke {
        switch eye {
        case .open: .init(.circle(Self.eye.x, Self.eye.y, 13), sparks: 13, Self.plum)
        case .wide: .init(.circle(Self.eye.x, Self.eye.y, 18), sparks: 17, Self.plum)
        case .happy: .init(.curve([(-101, -20), (-88, -34), (-75, -20)]), sparks: 8, Self.plum)
        case .inLove: .init(Self.heart(at: CGPoint(x: -88, y: -26), size: 0.17), sparks: 12, Color(hex: 0xFF2E4C))
        }
    }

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
}
