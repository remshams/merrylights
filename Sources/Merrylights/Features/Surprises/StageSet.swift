import MerryCore
import SwiftUI

/// The space a surprise plays in.
struct StageSet {
    let size: CGSize
    /// Seconds since the show started.
    let time: Double
    let surprise: Surprise
    let seed: Int
    let garland: GarlandLayout?
    /// The candles that burn on the Adventskranz, see `Performance.adventSundays`.
    var adventSundays = AdventSundays.candles
    /// What the Bleigießen reads from the metal.
    let fortune: Fortune
    /// The year that is coming or has just begun, see `Performance.newYear`.
    let newYear: Int
    /// Nil until the user stops the show, which then stands still.
    var farewell: Farewell?

    /// How far below the top edge shows push the top garland. Pushes reach far, so one height fits every charm size.
    static let garlandHeight: CGFloat = 30

    /// The same stage at another moment of the show.
    func at(_ time: Double) -> StageSet {
        StageSet(
            size: size, time: time, surprise: surprise, seed: seed, garland: garland, adventSundays: adventSundays,
            fortune: fortune, newYear: newYear)
    }

    /// The scale at which a show that is `width` wide fits on the stage. It never grows beyond `most`.
    func scale(toFit width: CGFloat, atMost most: CGFloat) -> CGFloat { min(most, size.width / width) }

    /// Every second show runs the other way.
    var isMirrored: Bool { !seed.isMultiple(of: 2) }
    var ground: CGFloat { size.height }
    var duration: Double { surprise.duration }

    /// The charms that hang from the top side.
    var topCharms: [HungCharm] { garland?.charms.filter(\.dangles) ?? [] }

    /// The charms on the top side that a show can put out: the lights, or all of them when none is a light.
    var breakableCharms: [HungCharm] {
        let lights = topCharms.filter(\.charm.isLight)
        return lights.isEmpty ? topCharms : lights
    }

    /// 0 to 1 while `time` goes from `start` to `end`.
    func progress(_ start: Double, _ end: Double) -> Double { Self.progress(start, end, at: time) }

    /// The same with a soft start and stop.
    func ease(_ start: Double, _ end: Double) -> Double { Self.ease(start, end, at: time) }

    /// `progress` at another moment than now, such as the moment something was let go.
    static func progress(_ start: Double, _ end: Double, at time: Double) -> Double {
        min(1, max(0, (time - start) / (end - start)))
    }

    /// `ease` at another moment than now.
    static func ease(_ start: Double, _ end: Double, at time: Double) -> Double {
        smooth(progress(start, end, at: time))
    }

    /// A soft start and stop for a value from 0 to 1.
    static func smooth(_ value: Double) -> Double { value * value * (3 - 2 * value) }

    /// 1 in the middle of the show, fading in and out over `edge` seconds.
    func fade(_ edge: Double) -> Double { min(progress(0, edge), 1 - progress(duration - edge, duration)) }

    /// Maps a path that runs left to right onto the direction of this show.
    func x(_ value: CGFloat) -> CGFloat { isMirrored ? size.width - value : value }

    /// `context` flipped around the middle of the stage when the show runs the other way.
    func mirrored(_ context: GraphicsContext) -> GraphicsContext {
        var stage = context
        if isMirrored {
            stage.translateBy(x: size.width, y: 0)
            stage.scaleBy(x: -1, y: 1)
        }
        return stage
    }

    /// The things an emitter has sent out `rate` times a second and that still live, which is `life` seconds. `born`
    /// is the moment of the emission and `age` the seconds since.
    func emissions(rate: Double, life: Double) -> [(index: Int, born: Double, age: Double)] {
        let newest = Int(time * rate)
        return (max(0, newest - Int(life * rate))...newest).compactMap { index in
            let born = Double(index) / rate
            let age = time - born
            return age >= 0 && age < life ? (index, born, age) : nil
        }
    }
}

extension [HungCharm] {
    func nearest(to x: CGFloat) -> HungCharm? { self.min { abs($0.anchor.x - x) < abs($1.anchor.x - x) } }
}
