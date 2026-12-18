import Foundation
import Testing

@testable import MerryCore

struct FadeSwitchTests {
    private enum Event {
        case press(Double)
        case release(Double)
    }

    private static func apply(_ event: Event, to fade: inout FadeSwitch) {
        switch event {
        case .press(let time): fade.press(at: time)
        case .release(let time): fade.release(at: time)
        }
    }

    private static func play(_ events: [Event]) -> FadeSwitch {
        var fade = FadeSwitch()
        for event in events { apply(event, to: &fade) }
        return fade
    }

    /// Presses and releases at rising times, many of them a double tap apart, with repeated presses and releases.
    private static func events(_ random: inout SeededRandom) -> [Event] {
        var time = 0.0
        return (0..<random.int(1...30)).map { _ in
            time += random.pick([0, FadeSwitch.doubleTap, random.double(0...1)])
            return random.bool() ? .press(time) : .release(time)
        }
    }

    @Test func fadesOnlyWhileHeld() {
        var fade = FadeSwitch()
        #expect(!fade.isFaded)
        fade.press(at: 10)
        #expect(fade.isHeld && fade.isFaded && !fade.isLocked)
        fade.release(at: 11)
        #expect(!fade.isFaded)
    }

    @Test func aDoubleTapLocksTheFadeUntilTheNextPress() {
        // The release is at 0, so the gap is exactly the double tap.
        var fade = Self.play([.press(-1), .release(0), .press(FadeSwitch.doubleTap)])
        #expect(fade.isLocked && fade.isHeld)
        fade.release(at: 10.5)
        #expect(fade.isLocked && fade.isFaded)
        fade.press(at: 20)
        #expect(!fade.isLocked && fade.isFaded)
        fade.release(at: 20.1)
        #expect(!fade.isFaded)
    }

    @Test func aSlowSecondPressOnlyHolds() {
        let fade = Self.play([.press(-1), .release(0), .press(FadeSwitch.doubleTap + 0.01), .release(1)])
        #expect(!fade.isFaded)
    }

    @Test func thePressesThatLockAndUnlockStartNoDoubleTap() {
        // The press right after the locking one unlocks, and the press right after the unlocking one only holds.
        let unlocked = Self.play([.press(0), .release(0.1), .press(0.2), .release(0.3), .press(0.4), .release(0.5)])
        #expect(!unlocked.isFaded)
        let held = Self.play([
            .press(0), .release(0.1), .press(0.2), .release(0.3), .press(5), .release(5.1), .press(5.2),
            .release(5.3),
        ])
        #expect(!held.isFaded)
    }

    @Test func aRepeatedPressWhileHeldChangesNothing() {
        let locked = Self.play([.press(0), .release(0.1), .press(0.2), .press(0.25), .release(0.3)])
        #expect(locked.isLocked)
        let held = Self.play([.press(0), .press(0.1), .release(0.2)])
        #expect(!held.isFaded)
        #expect(Self.play([.release(0)]) == FadeSwitch())
    }

    @Test func unlockingEndsOnlyTheLock() {
        var fade = Self.play([.press(0), .release(0.1), .press(0.2)])
        fade.unlock()
        #expect(!fade.isLocked && fade.isHeld)
        // The locking press started no double tap, so a quick press after an unlock only holds.
        fade.release(at: 0.3)
        fade.press(at: 0.4)
        #expect(!fade.isLocked)
    }

    @Test func aReleaseBeforeALockOrUnlockStartsNoDoubleTap() {
        // The release at 0.1 is within a double tap of the last press. Only the second press may lock, and the last
        // press only unlocks.
        let fade = Self.play([
            .press(0), .release(0.1), .press(0.2), .release(0.25), .press(0.3), .release(0.35), .press(0.4),
            .release(0.45),
        ])
        #expect(!fade.isFaded)
    }

    @Test func aPressFadesAndLettingGoLeavesOnlyALock() {
        forAll(seed: 12, Self.events) { events in
            var fade = FadeSwitch()
            return events.allSatisfy { event in
                Self.apply(event, to: &fade)
                switch event {
                case .press: return fade.isFaded && fade.isHeld
                case .release: return !fade.isHeld && fade.isFaded == fade.isLocked
                }
            }
        }
    }

    @Test func onlyAPressChangesTheLock() {
        forAll(seed: 13, Self.events) { events in
            var fade = FadeSwitch()
            return events.allSatisfy { event in
                let before = fade.isLocked
                Self.apply(event, to: &fade)
                if case .press = event { return true }
                return fade.isLocked == before
            }
        }
    }
}
