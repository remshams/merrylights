import MerryCore
import SwiftUI

/// A reindeer looks in from the side, sniffs, and sneezes into the garland.
enum ReindeerShow: SurpriseShow {
    static let stills = [(name: "reindeer", time: 5.75)]

    static func emblem(_ box: GraphicsContext) { CharmArt.draw(.reindeer, variant: 0, isLit: true, in: box) }

    private static let sneeze = 5.6
    private static let headSize: CGFloat = 330

    static func effects(_ set: StageSet) -> GarlandEffects {
        guard set.time > sneeze, set.time < sneeze + 0.6 else { return GarlandEffects() }
        let strength: Double = set.isMirrored ? 34 : -34
        return GarlandEffects(pushes: [
            .init(center: CGPoint(x: set.size.width / 2, y: 0), reach: set.size.width, strength: strength)
        ])
    }

    static func draw(_ set: StageSet, _ context: GraphicsContext) {
        let peek = set.ease(0.2, 1.5) * 0.6 + set.ease(2.2, 3) * 0.4 - set.ease(7.3, 8.6)
        let inhale = set.ease(sneeze - 1, sneeze) * (set.time < sneeze ? 1 : 0)
        let blow = set.time > sneeze ? exp(-(set.time - sneeze) * 3) : 0
        let y = set.size.height * 0.52 + sin(set.time * 1.4) * 6
        let x = set.x(-headSize * 0.55 + peek * headSize * 0.86 - inhale * 30 + blow * 55)
        let isBlinking = set.time.truncatingRemainder(dividingBy: 2.3) < 0.16 || inhale > 0.4 || blow > 0.25
        let tilt = (0.22 - inhale * 0.3 + blow * 0.3) * (set.isMirrored ? -1 : 1)
        context.picture(at: CGPoint(x: x, y: y), size: headSize, angle: tilt) { box in
            // The neck reaches back over the edge of the screen.
            box.paint(.blob([(24, 48), (16, 90), (32, 120), (48, 90), (40, 48)]), Paint.fur, outline: 1)
            CharmArt.draw(.reindeer, variant: 0, isLit: isBlinking, in: box)
        }
        let nose = CGPoint(x: x, y: y + headSize * 0.2)
        context.glow(at: nose, radius: 130, color: Color(hex: 0xFF3030), strength: 0.5 + 0.5 * sin(set.time * 3))
        breath(from: nose, blow: blow, set, context)
    }

    private static func breath(from nose: CGPoint, blow: Double, _ set: StageSet, _ context: GraphicsContext) {
        let direction: CGFloat = set.isMirrored ? -1 : 1
        if set.time > 2.5, set.time < sneeze - 1 {
            for index in 0..<5 {
                let age = (set.time * 0.8 + Double(index) / 5).truncatingRemainder(dividingBy: 1)
                context.fill(
                    .circle(nose.x + direction * (30 + age * 80), nose.y + 10 + sin(age * 5) * 6, 8 + age * 20),
                    with: .color(.white.opacity(0.3 * (1 - age))))
            }
        }
        guard set.time > sneeze, set.time < sneeze + 1.6 else { return }
        let age = set.time - sneeze
        for index in 0..<70 {
            let speed = 500 + scatter(index, 22) * 1200
            let spread = (scatter(index, 23) - 0.5) * 0.9
            let distance = speed * (1 - exp(-age * 2.2)) / 2.2 * 1.6
            let x = nose.x + direction * distance * cos(spread)
            let y = nose.y + distance * sin(spread) + age * age * 70
            context.fill(
                .circle(x, y, 3 + scatter(index, 24) * 7), with: .color(.white.opacity(0.9 * (1 - age / 1.6))))
        }
    }
}
