import AppKit
import Foundation
import MerryCore
import Testing

@testable import Merrylights

/// The overlay reads the settings from the stores. A setting that doesn't reach what it draws leaves its control doing
/// nothing, and the tests of MerryCore can't see that.
struct OverlayControllerTests {
    private let pointer = CGPoint(x: 300, y: 40)
    private let date = Date(timeIntervalSinceReferenceDate: 829_000_000)

    @Test func theGarlandSettingsReachTheDecorations() {
        let runtime = Snapshots.makeRuntime()
        runtime.garland.apply(.bakery)
        runtime.garland.size = GarlandStore.sizes.upperBound
        runtime.garland.isRetro = true
        runtime.twinkle.twinkle = Twinkle(pattern: .chase, tempo: 0.9)
        let look = runtime.makeOverlay().decorations(pointer: pointer, pointerOnScreen: pointer, at: date).look
        #expect(look.garland == GarlandPreset.bakery.garland)
        #expect(look.size == GarlandStore.sizes.upperBound)
        #expect(look.isRetro)
        #expect(look.twinkle == Twinkle(pattern: .chase, tempo: 0.9))
    }

    @Test func theGarlandOfAnotherOccasionTakesOverInTheDark() {
        let runtime = Snapshots.makeRuntime()
        let overlay = runtime.makeOverlay()
        let before = overlay.decorations(pointer: nil, pointerOnScreen: nil, at: date).look
        #expect(before.garland == GarlandPreset.classic.garland)
        runtime.occasions.choice = .newYear
        let look = overlay.decorations(pointer: nil, pointerOnScreen: nil, at: date).look
        #expect(look.garland == GarlandPreset.midnight.garland)
        #expect(look.takeover == LightSignal(0))
    }

    @Test func whatOtherAppsPlayReachesTheGarland() {
        let audio = OneTone()
        let runtime = Snapshots.makeRuntime(audio: audio)
        let overlay = runtime.makeOverlay()
        #expect(overlay.decorations(pointer: nil, pointerOnScreen: nil, at: date).look.notes == nil)
        runtime.listening.isOn = true
        _ = runtime.season.tick(
            now: date, Surroundings(idleSeconds: 0, pointerX: 0, isPointerAtGround: false, reducesMotion: false))
        #expect(overlay.decorations(pointer: nil, pointerOnScreen: nil, at: date).look.notes == [])
    }

    @Test func theGarlandStepsAsideOnlyWhenAsked() {
        let runtime = Snapshots.makeRuntime()
        let overlay = runtime.makeOverlay()
        runtime.garland.stepsAside = true
        #expect(overlay.decorations(pointer: pointer, pointerOnScreen: pointer, at: date).look.pointer == pointer)
        runtime.garland.stepsAside = false
        #expect(overlay.decorations(pointer: pointer, pointerOnScreen: pointer, at: date).look.pointer == nil)
    }

    /// Over the Dock, the pointer sweeps the snow, but leaves the garland alone.
    @Test func onlyTheSnowKnowsThePointerOutsideTheOverlay() {
        let runtime = Snapshots.makeRuntime()
        let overlay = runtime.makeOverlay()
        runtime.garland.stepsAside = true
        let outside = overlay.decorations(pointer: nil, pointerOnScreen: pointer, at: date)
        #expect(outside.weather.pointer == pointer)
        #expect(outside.look.pointer == nil)
        #expect(overlay.decorations(pointer: pointer, pointerOnScreen: pointer, at: date).weather.pointer == pointer)
    }

    @Test func theFadedOpacityReachesTheDecorationsWithItsPreview() {
        let runtime = Snapshots.makeRuntime()
        let overlay = runtime.makeOverlay()
        #expect(!overlay.decorations(pointer: nil, pointerOnScreen: nil, at: date).look.isFaded)
        runtime.garland.setFadedOpacity(0.5, at: UptimeClock.now)
        let look = overlay.decorations(pointer: nil, pointerOnScreen: nil, at: date).look
        #expect(look.fadedOpacity == 0.5)
        #expect(look.isFaded)
    }

    @Test func aGarlandThatIsOffIsNotShown() {
        let runtime = Snapshots.makeRuntime()
        let overlay = runtime.makeOverlay()
        #expect(overlay.decorations(pointer: nil, pointerOnScreen: nil, at: date).showsGarland)
        runtime.garland.isOn = false
        #expect(!overlay.decorations(pointer: nil, pointerOnScreen: nil, at: date).showsGarland)
    }

    @Test func theFadePreviewShowsAGarlandThatIsOff() {
        let runtime = Snapshots.makeRuntime()
        let overlay = runtime.makeOverlay()
        runtime.garland.isOn = false
        runtime.garland.holdFadedOpacity()
        let decorations = overlay.decorations(pointer: nil, pointerOnScreen: nil, at: date)
        #expect(decorations.showsGarland)
        #expect(decorations.look.isFaded)
    }

    /// The season decides what hangs. A surprise that plays with the lights brings a garland when they are off.
    @Test func theGarlandOfASurpriseIsShownWithTheLightsOff() {
        let runtime = Snapshots.makeRuntime()
        runtime.garland.apply(.bakery)
        runtime.garland.isOn = false
        runtime.surprises.play(.cat, now: date)
        let decorations = runtime.makeOverlay().decorations(pointer: nil, pointerOnScreen: nil, at: date)
        #expect(decorations.showsGarland)
        #expect(decorations.look.garland == runtime.season.shownGarland(at: UptimeClock.now))
        #expect(decorations.look.garland != GarlandPreset.bakery.garland)
    }

    /// Its lights must not come back to full brightness right before it goes.
    @Test func theGarlandOfAStoppedSurpriseFadesAwayWithTheLightsOff() {
        let runtime = Snapshots.makeRuntime()
        let overlay = runtime.makeOverlay()
        runtime.surprises.play(.burnedOutBulb, now: date)
        runtime.surprises.stop(now: date)
        #expect(!overlay.decorations(pointer: nil, pointerOnScreen: nil, at: date).look.isFaded)
        runtime.garland.isOn = false
        let look = overlay.decorations(pointer: nil, pointerOnScreen: nil, at: date).look
        #expect(look.isFaded)
        #expect(look.fadedOpacity == 0)
        // With the lights on, a surprise also borrows a garland while the user's has a bare top.
        runtime.garland.isOn = true
        runtime.garland.garland = Garland(left: [.builtIn(.bell)])
        #expect(overlay.decorations(pointer: nil, pointerOnScreen: nil, at: date).look.isFaded)
    }

    /// Only behind the windows, and counted from the top left of the overlay, which is not the corner of the screen.
    @Test func theOverlayKnowsTheWindowsInFrontOfIt() {
        let window = CGRect(x: 300, y: 200, width: 400, height: 100)
        let runtime = Snapshots.makeRuntime(
            desktop: DesktopReader(
                pointer: { .zero }, isButtonPressed: { false }, windows: { [DesktopWindow(id: 1, frame: window)] },
                reducesMotion: { false }))
        let overlay = runtime.makeOverlay()
        let area = CGRect(x: 50, y: 80, width: 900, height: 600)
        runtime.garland.level = .aboveWindows
        #expect(overlay.windows(before: area).isEmpty)
        runtime.garland.level = .onDesktop
        let corner = Desktop.topLeft(of: area)
        #expect(
            overlay.windows(before: area)
                == [CGRect(x: 300 - corner.x, y: 200 - corner.y, width: 400, height: 100)])
    }

    /// Until the look, an Escape goes to the app in front instead of stopping the surprise.
    @Test func aNewSurpriseIsLookedForAtOnceAndThenOnlyNowAndThen() {
        var looks = WindowLooks()
        func isDue(_ now: Date, _ seenSurprise: Date?) -> Bool { looks.isDue(at: now, seenSurprise: seenSurprise) }
        let soon = date.addingTimeInterval(WindowLooks.interval / 4)
        let next = date.addingTimeInterval(WindowLooks.interval / 2)
        let late = next.addingTimeInterval(WindowLooks.interval * 1.1)
        #expect(isDue(date, nil))
        #expect(!isDue(soon, nil))
        #expect(isDue(soon, soon))
        #expect(!isDue(next, soon))
        #expect(isDue(next, next), "Another surprise took its place")
        #expect(!isDue(next, nil), "The end of a surprise needs no look")
        #expect(isDue(next, next), "It was hidden and is back")
        #expect(isDue(late, nil))
    }

    /// A window covers the whole surprise, so this test never takes Escape from the Mac it runs on.
    @Test func theOverlayLooksForWindowsWhenASurpriseStarts() async throws {
        var looks = 0
        let everywhere = CGRect(x: -50_000, y: -50_000, width: 100_000, height: 100_000)
        let runtime = Snapshots.makeRuntime(
            desktop: DesktopReader(
                pointer: { .zero }, isButtonPressed: { false },
                windows: {
                    looks += 1
                    return [DesktopWindow(id: 1, frame: everywhere)]
                }, reducesMotion: { false }))
        runtime.garland.level = .onDesktop
        let others = Set(NSApp.windows)
        let overlay = runtime.makeOverlay()
        overlay.update(isHidden: false)
        let panels = NSApp.windows.filter { !others.contains($0) }
        defer { panels.forEach { $0.close() } }
        // fixed-wait: the window server needs a moment before it reports the new window as visible, and never does behind a
        // sleeping display.
        try await Task.sleep(for: .seconds(0.3))
        overlay.update(isHidden: false)
        #expect(looks == 0)
        runtime.surprises.play(.train, now: .now)
        overlay.update(isHidden: false)
        // Behind a sleeping display or a full-screen app, nobody sees the surprise.
        #expect((looks > 0) == panels.contains { $0.occlusionState.contains(.visible) })
    }

    @Test func theSnowSettingsReachTheDecorations() {
        let runtime = Snapshots.makeRuntime()
        runtime.snow.amount = 0.9
        runtime.snow.windiness = 0.8
        runtime.snow.settles = false
        runtime.snow.startSquall()
        let decorations = runtime.makeOverlay().decorations(pointer: pointer, pointerOnScreen: pointer, at: date)
        #expect(decorations.weather == runtime.snow.weather(at: date.timeIntervalSinceReferenceDate, pointer: pointer))
        #expect(decorations.weather.amount == 0.9)
        #expect(!decorations.weather.settles)
        #expect(decorations.look.wind == runtime.snow.breeze)
        #expect(decorations.look.wind > 0)
        #expect(decorations.squallCount == 1)
    }

    @Test func calmSnowReachesTheDecorations() {
        let runtime = Snapshots.makeRuntime()
        runtime.snow.isCalm = true
        #expect(runtime.makeOverlay().decorations(pointer: nil, pointerOnScreen: nil, at: date).weather.isCalm)
    }

    @Test func aSurpriseReachesTheDecorations() {
        let runtime = Snapshots.makeRuntime()
        runtime.surprises.play(.cat, now: date)
        #expect(
            runtime.makeOverlay().decorations(pointer: nil, pointerOnScreen: nil, at: date).performance?.surprise
                == .cat)
    }
}

/// Another app that plays a G as soon as somebody listens.
private final class OneTone: SystemAudio {
    let permissionHolder = "tests"
    func start(
        onAnswer: @escaping @MainActor () -> Void, onTones: @escaping @MainActor (Set<Int>, Double) -> Void,
        onFailure: @escaping @MainActor () -> Void
    ) {
        onTones([7], UptimeClock.now)
    }
    func stop() {}
    func checkOtherApps(report: @escaping @MainActor (OtherApps) -> Void) {}
}
