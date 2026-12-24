import Foundation

/// A rocket in the sky of the night show.
public struct NightRocket: Equatable, Sendable {
    /// Seconds since the launch.
    public let age: Double
    /// Where it bursts, as a fraction of the width of the sky.
    public let x: Double
    /// Tells rockets apart, from 0 up. Rockets that follow each other have different numbers.
    public let number: Int
    /// The size of the burst, where 1 is the size on the desktop.
    public let scale: Double
}

/// When rockets rise in the night show. It works out every rocket from the time and the start of the show. So nothing
/// piles up in a show that runs for hours, and one that starts in the middle of the evening has the right number of
/// rockets at once.
enum RocketTimetable {
    /// The pace from one moment on. Times are in seconds, and `start` counts from midnight on New Year's Eve.
    struct Phase {
        let start: Int
        /// One rocket rises in each stretch of this many seconds.
        let pause: Int
        /// A small show of a minute begins each time this many seconds are over, for everybody who isn't there at
        /// midnight. Nil for none.
        var smallShows: Int?
        var scale = 1.0
    }

    private static let minute = 60
    private static let hour = 60 * minute
    /// Seconds between the rockets of a show. More of them would flash too often (ADR 0005).
    private static let showPause = 1

    /// Seconds between the rockets of an ordinary day at New Year, which rise one by one now and then.
    static let quietPause = 45
    /// How long a small show takes.
    private static let smallShow = minute

    static let phases = [
        Phase(start: .min, pause: quietPause),
        Phase(start: -6 * hour, pause: 12, smallShows: 15 * minute),
        Phase(start: -hour, pause: 8, smallShows: 5 * minute),
        Phase(start: -30 * minute, pause: 5, smallShows: 5 * minute),
        // The big show. Its bursts are bigger and overlap.
        Phase(start: 0, pause: showPause, scale: 1.4),
        Phase(start: 10 * minute, pause: 3, smallShows: 5 * minute),
        Phase(start: 20 * minute, pause: 5, smallShows: 5 * minute),
        Phase(start: 30 * minute, pause: 10, smallShows: 15 * minute),
        Phase(start: hour, pause: 15, smallShows: 15 * minute),
        Phase(start: 90 * minute, pause: 30, smallShows: 15 * minute),
        Phase(start: 2 * hour, pause: quietPause),
    ]

    /// The rockets in the air, the oldest first. `time` is in seconds since midnight on New Year's Eve and negative
    /// before it. `life` is how long a rocket shows. `opening` is when the night show started. On New Year's Eve a small
    /// show opens it, so nobody who starts it has to wait for one.
    static func rockets(at time: Double, life: Double, opening: Double? = nil) -> [NightRocket] {
        let opening = opening.map { Int($0.rounded(.down)) }
        return (Int((time - life).rounded(.down))...Int(time.rounded(.down))).compactMap { second in
            guard let phase = phases.last(where: { $0.start <= second }) else { return nil }
            var pause = phase.pause
            if let smallShows = phase.smallShows {
                let isOpening = opening.map { ($0..<$0 + smallShow).contains(second) } ?? false
                if isOpening || remainder(second, smallShows) < smallShow { pause = showPause }
            }
            return rocket(risingIn: second, pause: pause, scale: phase.scale, at: time)
                .flatMap { $0.age >= 0 && $0.age < life ? $0 : nil }
        }
    }

    /// At most one rocket rises in a second, and only in its first half. So two are never less than half a second
    /// apart, also when the pace changes.
    private static func rocket(risingIn second: Int, pause: Int, scale: Double, at time: Double) -> NightRocket? {
        let stretch = (second - remainder(second, pause)) / pause
        // In the first half of its stretch, so rockets are spread unevenly but never bunch up.
        guard remainder(second, pause) == Int(scatter(stretch, 41) * Double(pause) / 2) else { return nil }
        // Steps of the golden ratio spread neighbors far apart and never repeat a place soon.
        let share = Double(stretch) * 0.618_034
        return NightRocket(
            age: time - Double(second) - scatter(second, 40) / 2, x: 0.1 + 0.8 * (share - share.rounded(.down)),
            number: abs(stretch), scale: scale * (0.85 + 0.3 * scatter(stretch, 42)))
    }

    /// Never negative, so it also works before midnight.
    private static func remainder(_ value: Int, _ divisor: Int) -> Int {
        let rest = value % divisor
        return rest < 0 ? rest + divisor : rest
    }
}
