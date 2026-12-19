import CoreGraphics
import Foundation
import Testing

@testable import MerryCore

struct WindowMotionTests {
    /// Moves a window along `path`, which gives its place at a time, and returns the pushes of the turns.
    private func play(
        _ motion: inout WindowMotion, seconds: Double, framesPerSecond: Double = 60, _ path: (Double) -> CGVector
    ) -> [CGVector] {
        var last = path(0)
        return (1...Int(seconds * framesPerSecond)).compactMap { frame in
            let place = path(Double(frame) / framesPerSecond)
            motion.move(by: CGVector(dx: place.dx - last.dx, dy: place.dy - last.dy))
            last = place
            return motion.advance(by: 1 / framesPerSecond)
        }
    }

    private func wave(_ reach: Double, _ perSecond: Double) -> (Double) -> Double {
        { time in reach * sin(time * perSecond * 2 * .pi) }
    }

    /// Four times there and back. A busy Mac may skip every other frame.
    @Test(arguments: [30.0, 60])
    func aShakeCountsEachTurn(framesPerSecond: Double) {
        var motion = WindowMotion()
        let wave = wave(85, 2.5)
        _ = play(&motion, seconds: 0.2, framesPerSecond: framesPerSecond) { _ in .zero }
        let pushes = play(&motion, seconds: 1.7, framesPerSecond: framesPerSecond) { CGVector(dx: wave($0), dy: 0) }
        #expect(pushes.count == 8)
        #expect(motion.turns == 8)
        // The snow flies on in the direction the window came from.
        #expect(pushes.map(\.dx) == [1, -1, 1, -1, 1, -1, 1, -1])
        #expect(pushes.allSatisfy { $0.dy == 0 })
    }

    @Test func aWindowShakesUpAndDownAndAcrossToo() throws {
        let wave = wave(85, 3.6)
        var motion = WindowMotion()
        let down = try #require(play(&motion, seconds: 0.3) { CGVector(dx: 0, dy: wave($0)) }.first)
        #expect(down == CGVector(dx: 0, dy: 1))
        motion = WindowMotion()
        let across = try #require(play(&motion, seconds: 0.3) { CGVector(dx: wave($0), dy: -wave($0)) }.first)
        #expect(abs(across.dx - 0.5.squareRoot()) < 0.001)
        #expect(abs(across.dy + 0.5.squareRoot()) < 0.001)
    }

    /// Moving a window to and fro to find its place is no shake.
    @Test func slowTurnsAreNoShake() {
        var motion = WindowMotion()
        let wave = wave(60, 0.8)
        #expect(play(&motion, seconds: 5) { CGVector(dx: wave($0), dy: 0) }.isEmpty)
        #expect(motion.turns == 0)
    }

    @Test func aStopBeforeTheWayBackIsNoShake() {
        var motion = WindowMotion()
        let pushes = play(&motion, seconds: 1) { time in
            CGVector(dx: 1000 * (min(time, 0.3) - max(0, time - 0.6)), dy: 0)
        }
        #expect(pushes.isEmpty)
    }

    @Test func aFastCornerIsNoShake() {
        var motion = WindowMotion()
        let pushes = play(&motion, seconds: 0.6) { time in
            CGVector(dx: 1000 * min(time, 0.3), dy: 1000 * max(0, time - 0.3))
        }
        #expect(pushes.isEmpty)
    }

    @Test func aShakeIsOverAfterAPause() {
        var motion = WindowMotion()
        let wave = wave(85, 3.6)
        _ = play(&motion, seconds: 1) { CGVector(dx: wave($0), dy: 0) }
        let turns = motion.turns
        #expect(turns > 4)
        _ = play(&motion, seconds: 0.8) { _ in .zero }
        #expect(motion.turns == turns)
        _ = play(&motion, seconds: 0.8) { _ in .zero }
        #expect(motion.turns == 0)
    }

    @Test func aWindowRestsAShortWhileAfterItsLastStep() {
        var motion = WindowMotion()
        #expect(!motion.isMoving)
        motion.move(by: .zero)
        #expect(!motion.isMoving)
        _ = play(&motion, seconds: 0.5) { CGVector(dx: 100 * $0, dy: 0) }
        #expect(motion.isMoving)
        _ = play(&motion, seconds: 0.3) { _ in .zero }
        #expect(motion.isMoving)
        _ = play(&motion, seconds: 0.3) { _ in .zero }
        #expect(!motion.isMoving)
        #expect(motion.lead == .zero)
    }

    /// Where an even movement will be when the frame shows.
    @Test func theLeadGrowsWithTheSpeed() {
        func lead(_ speed: Double) -> CGVector {
            var motion = WindowMotion()
            _ = play(&motion, seconds: 0.5) { CGVector(dx: speed * $0, dy: -speed * $0) }
            return motion.lead
        }
        let (slow, fast) = (lead(300), lead(900))
        #expect(slow.dx > 1 && slow.dx < 10)
        #expect(abs(slow.dy + slow.dx) < 0.001)
        #expect(abs(fast.dx - 3 * slow.dx) < 0.001)
    }

    /// The prediction has to be better than none, also where a shaken window turns around.
    @Test func theLeadIsCloseToWhereAShakenWindowWillBe() {
        var motion = WindowMotion()
        let wave = wave(85, 3.6)
        var (missed, trailed) = (0.0, 0.0)
        for frame in 1...120 {
            let time = Double(frame) / 60
            motion.move(by: CGVector(dx: wave(time) - wave(time - 1.0 / 60), dy: 0))
            _ = motion.advance(by: 1.0 / 60)
            let ahead = wave(time + WindowMotion.delay) - wave(time)
            guard frame > 4 else { continue }
            missed = max(missed, abs(ahead - motion.lead.dx))
            trailed = max(trailed, abs(ahead))
        }
        #expect(trailed > 15)
        #expect(missed < trailed / 2)
    }

    /// A window that a shortcut puts elsewhere is there at once, so its snow must not fly ahead.
    @Test func aWindowThatJumpsHasNoLead() {
        var motion = WindowMotion()
        _ = play(&motion, seconds: 0.2) { _ in .zero }
        motion.move(by: CGVector(dx: 700, dy: 0))
        for _ in 0..<5 {
            #expect(motion.advance(by: 1.0 / 60) == nil)
            #expect(motion.lead == .zero)
        }
    }

    @Test func aFrameWithoutTimeChangesNothing() {
        var motion = WindowMotion()
        _ = play(&motion, seconds: 0.2) { CGVector(dx: 600 * $0, dy: 0) }
        let before = motion
        #expect(motion.advance(by: 0) == nil)
        #expect(motion == before)
    }
}
