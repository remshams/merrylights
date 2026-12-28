import Foundation
import MerryCore

/// Who eats what at which stroke. The bell keeps time and the hamster doesn't, so every grape goes in another way.
/// Points are measured from the hamster's feet, times are seconds since the start of the show.
enum GrapeMeal {
    /// A stop on a grape's way to the mouth. `lift` is how high it flies on the way there.
    struct Hop {
        let time: Double
        let place: CGPoint
        var lift: CGFloat = 0
    }

    struct Bite {
        /// When a hand takes the grape from the stand.
        let picked: Double
        /// Until when the hand holds it.
        let carried: Double
        let hops: [Hop]
        /// Both hands hold it.
        var isHeldByBoth = false
        /// It is in the mouth.
        var eaten: Double { hops.last?.time ?? picked }
    }

    // MARK: Strokes

    static let count = 12
    private static let firstStroke = 3.4
    /// Seconds between two strokes. The bell takes a deep breath before the last one.
    private static let beat = 0.8
    /// The bell waits a moment longer after some strokes, so that everybody sees what happens to the grape.
    private static let rests = [(after: 8, length: 0.15), (after: 9, length: 0.2), (after: 10, length: 0.2)]
    static let midnight = 13.3

    /// `number` goes from 1 to 12.
    static func stroke(_ number: Int) -> Double {
        number == count
            ? midnight
            : firstStroke + beat * Double(number - 1) + rests.reduce(0) { $0 + ($1.after < number ? $1.length : 0) }
    }

    /// How many strokes the bell has struck.
    static func strokes(at time: Double) -> Int { (1...count).count { stroke($0) <= time } }

    // MARK: Bites

    /// Until then it enjoys the third grape and misses the fourth stroke.
    static let wakesUp = stroke(4) + 0.3
    /// How long the sixth grape balances on the hat.
    static let balance = 0.42
    /// The ninth grape bounces off a cheek, and comes back from the bell after the tenth stroke.
    static let leavesCheek = stroke(9) + 0.05
    static let comesBack = stroke(10) + 0.42

    /// In front of the mouth.
    private static let lips = CGPoint(x: 0, y: Hamster.mouth.y + 1)
    /// It holds the last grape up and looks at it.
    private static let offering = CGPoint(x: 62, y: -168)

    /// In the order in which they are eaten. The fourth stroke comes while it still enjoys the third grape.
    static let bites: [Bite] = [
        bite(1, picked: -0.6, carried: 0.1, [(0.1, Hamster.mouth, 0)], both: true),
        bite(2, picked: -0.4, carried: 0.05, [(0.05, Hamster.mouth, 0)]),
        // Thrown up and caught.
        bite(3, picked: -0.5, carried: -0.2, [(-0.2, CGPoint(x: 40, y: -120), 0), (0.32, Hamster.mouth, 150)]),
        // Two at once, to catch up.
        bite(5, picked: -0.25, carried: 0, [(0, Hamster.mouth, 0)]),
        bite(5, picked: 0.05, carried: 0.25, [(0.25, Hamster.mouth, 0)]),
        // It slips out of the hand and lands on the hat.
        bite(
            6, picked: -0.4, carried: -0.25,
            [
                (-0.25, CGPoint(x: 50, y: -110), 0), (0, Hamster.hatTip, 70), (balance, Hamster.hatTip, 0),
                (0.72, Hamster.mouth, 34),
            ]),
        bite(7, picked: -0.05, carried: 0.2, [(0.2, Hamster.mouth, 0)]),
        // The cheeks are so wide that they knock against the stand.
        bite(8, picked: 0, carried: 0, [(0.46, Hamster.mouth, 130)]),
        // It jumps off a cheek up to the bell, and the next stroke sends it back.
        bite(
            9, picked: -0.35, carried: -0.2,
            [
                (-0.2, CGPoint(x: 100, y: -112), 0), (leavesCheek - stroke(9), CGPoint(x: 74, y: -160), 34),
                (stroke(10) - stroke(9), TwelveGrapesShow.bell, 60), (comesBack - stroke(9), Hamster.mouth, 70),
            ]),
        bite(10, picked: 0.5, carried: 0.68, [(0.68, Hamster.mouth, 0)]),
        // It is full. The grape has to be pushed.
        bite(
            11, picked: -0.12, carried: 0.44, [(0.1, lips, 0), (0.36, lips, 0), (0.44, Hamster.mouth, 0)], both: true),
        // The last one stays in the open mouth for a moment.
        bite(
            12, picked: -0.85, carried: 0.1,
            [(-0.6, offering, 0), (-0.1, offering, 0), (0.08, lips, 0), (0.3, lips, 0), (0.36, Hamster.mouth, 0)]),
    ]

    private static func bite(
        _ number: Int, picked: Double, carried: Double, _ hops: [(Double, CGPoint, CGFloat)], both: Bool = false
    ) -> Bite {
        let stroke = stroke(number)
        return Bite(
            picked: stroke + picked, carried: stroke + carried,
            hops: hops.map { Hop(time: stroke + $0.0, place: $0.1, lift: $0.2) }, isHeldByBoth: both)
    }

    /// Where a grape is after it left its `home` on the stand. Nil before that and once it is eaten.
    static func place(of bite: Bite, from home: CGPoint, at time: Double) -> CGPoint? {
        guard time >= bite.picked, time < bite.eaten else { return nil }
        var from = Hop(time: bite.picked, place: home)
        for hop in bite.hops {
            if time < hop.time {
                let way = StageSet.progress(from.time, hop.time, at: time)
                let spot = from.place.mixed(with: hop.place, by: hop.lift > 0 ? way : StageSet.smooth(way))
                return CGPoint(x: spot.x, y: spot.y - 4 * hop.lift * way * (1 - way))
            }
            from = hop
        }
        return nil
    }

    // MARK: Cheeks

    /// How many grapes are in a cheek. They go to each side in turn, and the cheek quivers after each one.
    static func grapes(inLeft isLeft: Bool, at time: Double) -> Double {
        bites.enumerated().reduce(0) { sum, bite in
            guard bite.offset.isMultiple(of: 2) == isLeft else { return sum }
            let age = time - bite.element.eaten
            return age > 0 ? sum + 1 - exp(-6 * age) * cos(13 * age) : sum
        }
    }
}
