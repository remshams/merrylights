import MerryCore
import SwiftUI

/// What flies around the digits while they fight and party.
extension GraphicsContext {
    /// A cloud that hides somebody who changes clothes. `age` is 0 when it hides everything.
    func changingCloud(at spot: CGPoint, age: Double) {
        clothes(at: spot, age: age + 0.2)
        guard age > -0.25, age < 0.5 else { return }
        let grows = StageSet.ease(-0.25, -0.08, at: age)
        let drifts = StageSet.progress(0.05, 0.5, at: age)
        var (cloud, light) = (Path(), Path())
        for index in 0..<16 {
            // Puffs beside each other and on top of each other, which fly apart and get smaller.
            let (column, row) = (Double(index % 3) - 1, Double(index / 3) - 2)
            let size = 40 + 14 * scatter(index, 64)
            let gone = StageSet.ease(0.35 * scatter(index, 68), 0.45 + 0.55 * scatter(index, 68), at: drifts)
            let way = 1 + 0.7 * drifts
            let puff = CGPoint(
                x: spot.x + (column * 40 + 36 * (scatter(index, 65) - 0.5)) * way,
                y: spot.y + (row * 42 + 44 * (scatter(index, 69) - 0.5)) * way)
            let radius = size * grows * (1 - gone)
            guard radius > 3 else { continue }
            cloud.addPath(.circle(puff.x, puff.y, radius))
            light.addPath(.circle(puff.x - radius * 0.12, puff.y - radius * 0.16, radius * 0.8))
        }
        ink(cloud, 4)
        fill(cloud, with: .color(Paint.frost))
        fill(light, with: .color(Paint.snow))
    }

    /// Whatever it does not want to wear at the beach flies out of the cloud: a sock, trunks and a tie.
    private func clothes(at spot: CGPoint, age: Double) {
        guard age > 0, age < 1.1 else { return }
        let pieces: [(shape: Path, color: Color, side: CGFloat)] = [
            (.polygon([(-6, -16), (6, -16), (6, 4), (18, 8), (16, 16), (-6, 14)]), Paint.carrot, 1.3),
            (
                .polygon([(-18, -11), (18, -11), (20, 12), (4, 12), (0, 0), (-4, 12), (-20, 12)]),
                Color(hex: 0x2D8CFF), 0.9
            ),
            (.polygon([(-5, -18), (5, -18), (3, -10), (8, 10), (0, 18), (-8, 10), (-3, -10)]), Paint.wine, 0.5),
        ]
        for (index, piece) in pieces.enumerated() {
            let place = CGPoint(
                x: spot.x + piece.side * (30 + 170 * age),
                y: spot.y - 60 - (560 - 70 * Double(index % 2)) * age + 860 * age * age)
            guard place.y < 0 else { continue }
            var cloth = self
            cloth.translateBy(x: place.x, y: place.y)
            cloth.scaleBy(x: 1.5, y: 1.5)
            cloth.rotate(by: .radians(age * 6 * piece.side + Double(index)))
            cloth.paint(piece.shape, piece.color, outline: 1.8)
        }
    }

    /// Splinters that fly off a crack and fall to the ground at 0.
    func chips(at spot: CGPoint, age: Double, color: Color) {
        guard age > 0, age < 0.9 else { return }
        for index in 0..<7 {
            let side = scatter(index, 66) * 2 - 1
            let place = CGPoint(
                x: spot.x + side * (12 + 150 * age),
                y: spot.y - (60 + 140 * scatter(index, 67)) * age + 620 * age * age)
            guard place.y < 0 else { continue }
            var chip = self
            chip.translateBy(x: place.x, y: place.y)
            chip.rotate(by: .radians(age * 9 + Double(index)))
            chip.paint(.polygon([(-10, -6), (10, -8), (3, 10)]), color, outline: 1.4)
        }
    }

    /// Confetti that shoots up at both ends of a row and flutters down to the ground at 0.
    func confetti(from left: CGFloat, to right: CGFloat, age: Double) {
        guard age > 0, age < 2.6 else { return }
        let colors = [Paint.cranberry, Paint.gold, Color(hex: 0x2D8CFF), Paint.pine, Paint.pigCheek]
        for index in 0..<90 {
            let side: CGFloat = index.isMultiple(of: 2) ? -1 : 1
            let (middle, reach) = ((left + right) / 2, (right - left) / 2)
            let speed = 0.35 + 0.65 * scatter(index, 62)
            // Up from both ends of the row, and then it flutters down.
            let out = 1 - exp(-age * 2.4)
            let x = middle + side * (reach - reach * 1.2 * speed * out) + 16 * sin(age * 5 + Double(index))
            let y = -60 - (300 + 190 * scatter(index, 63)) * out + 130 * age * age
            guard y < 20 else { continue }
            var paper = self
            paper.translateBy(x: x, y: y)
            paper.rotate(by: .radians(age * 6 + Double(index)))
            paper.scaleBy(x: 1, y: cos(age * 9 + Double(index) * 1.3))
            paper.paint(.box(-6, -4, 12, 8, round: 1), colors[index % colors.count], outline: 1)
        }
    }
}
