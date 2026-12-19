import CoreGraphics
import Foundation

/// How a window moves, from its places in the last frames.
struct WindowMotion: Equatable, Sendable {
    private struct Step: Equatable {
        let shift: CGVector
        let seconds: Double
    }

    /// By the time a frame shows, a window is this many seconds further than macOS reports. Measured on a video of the
    /// screen.
    static let delay = 0.012
    /// A window that gets further ahead than this was not dragged. It jumped, for example to a half of the screen.
    private static let farthestLead = 45.0
    /// Only a stroke faster than this, in points per second, is part of a shake. Someone who puts a window in its place
    /// moves slower before they turn around.
    private static let slowestStroke = 400.0
    /// A shaken window turns around within this many seconds.
    private static let longestTurn = 0.1
    /// A shake ends this many seconds after its last turn.
    private static let pause = 1.2
    /// A window rests this many seconds after its last step.
    private static let restAfter = 0.5

    /// How far to draw the snow ahead of the window's last known place, so it doesn't trail behind.
    private(set) var lead = CGVector.zero
    /// How often the window turned around in the current shake.
    private(set) var turns = 0

    /// Newest first. macOS reports places unevenly, so one step alone says little.
    private var steps: [Step] = []
    private var shift = CGVector.zero
    /// The direction of the last fast movement, and for how long the window has been slower since.
    private var stroke = CGVector.zero
    private var sinceStroke = 0.0
    private var sinceTurn = 0.0
    private var sinceMove = restAfter

    var isMoving: Bool { sinceMove < Self.restAfter }

    /// Notes that the window moved since the last frame.
    mutating func move(by distance: CGVector) {
        guard distance != .zero else { return }
        shift.dx += distance.dx
        shift.dy += distance.dy
        sinceMove = 0
    }

    /// Ends a frame. Returns the direction in which the window went when a shake turned it around, which is where its
    /// snow still wants to go.
    mutating func advance(by seconds: Double) -> CGVector? {
        guard seconds > 0 else { return nil }
        steps = [Step(shift: shift, seconds: seconds)] + steps.prefix(3)
        shift = .zero
        sinceMove += seconds
        sinceTurn += seconds
        if sinceTurn > Self.pause { turns = 0 }
        guard steps.count == 4 else { return nil }
        let velocity = CGVector(dx: velocity(0, \.dx), dy: velocity(0, \.dy))
        updateLead(velocity)
        return turn(velocity, after: seconds)
    }

    /// The average over two steps.
    private func velocity(_ first: Int, _ axis: KeyPath<CGVector, CGFloat>) -> Double {
        (steps[first].shift[keyPath: axis] + steps[first + 1].shift[keyPath: axis])
            / (steps[first].seconds + steps[first + 1].seconds)
    }

    private mutating func updateLead(_ velocity: CGVector) {
        func ahead(_ speed: Double, _ axis: KeyPath<CGVector, CGFloat>) -> Double {
            let halfway = steps.reduce(0) { $0 + $1.seconds } / 2
            // The full change overshoots where the window turns around.
            let change = (speed - self.velocity(2, axis)) / halfway * 0.7
            // The average is as old as the middle of its two steps.
            let now = speed + change * (steps[0].seconds + steps[1].seconds) / 2
            return now * Self.delay + change * Self.delay * Self.delay / 2
        }
        lead = CGVector(dx: ahead(velocity.dx, \.dx), dy: ahead(velocity.dy, \.dy))
        if hypot(lead.dx, lead.dy) > Self.farthestLead { lead = .zero }
    }

    private mutating func turn(_ velocity: CGVector, after seconds: Double) -> CGVector? {
        let speed = hypot(velocity.dx, velocity.dy)
        guard speed > Self.slowestStroke else {
            sinceStroke += seconds
            return nil
        }
        let old = stroke
        let isTurn = sinceStroke < Self.longestTurn && old.dx * velocity.dx + old.dy * velocity.dy < 0
        stroke = CGVector(dx: velocity.dx / speed, dy: velocity.dy / speed)
        sinceStroke = 0
        guard isTurn else { return nil }
        turns += 1
        sinceTurn = 0
        return old
    }
}
