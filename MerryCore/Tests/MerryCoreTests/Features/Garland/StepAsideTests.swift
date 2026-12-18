import CoreGraphics
import Testing

@testable import MerryCore

struct StepAsideTests {
    private static let size: CGFloat = 40
    private static let star = Charm.builtIn(.star)
    private static let bulb = Charm.builtIn(.fairyLight)

    /// A charm hanging straight down from `anchor`, so its body covers `anchor.x ± size / 2` and `anchor.y + size`.
    private static func hanging(_ charm: Charm = star, at anchor: CGPoint, on spot: Garland.Spot = .side(.top))
        -> HungCharm
    {
        HungCharm(charm: charm, spot: spot, anchor: anchor, hangAngle: 0, variant: 0, order: 0)
    }

    private static let toolbarTops: [(CGFloat, Bool)] = [
        (StepAside.toolbarDepth / 2, true),
        (10 + size - 1, true),
        (10 + size + 1, false),
        (10 - StepAside.toolbarDepth + 1, true),
        (10 - StepAside.toolbarDepth - 1, false),
    ]
    private static let toolbarLefts: [(CGFloat, Bool)] = [
        (500 + size / 2 - 1, true),
        (500 + size / 2 + 1, false),
    ]
    private static let toolbarRights: [(CGFloat, Bool)] = [
        (500 - size / 2 + 1, true),
        (500 - size / 2 - 1, false),
    ]
    private static let stripLefts: [(CGFloat, Bool)] = [
        (30 + size / 2 - 1, true),
        (30 + size / 2 + 1, false),
        (30 - size / 2 - StepAside.stripWidth + 1, true),
        (30 - size / 2 - StepAside.stripWidth - 1, false),
    ]
    private static let stripBottoms: [(CGFloat, Bool)] = [
        (400 + 1, true),
        (400 - 1, false),
    ]

    private static let fadingSpots: [(Garland.Spot, Bool)] = [
        (.side(.top), true), (.side(.left), true), (.corner(.topLeft), true), (.corner(.topRight), true),
        (.side(.right), false), (.side(.bottom), false), (.corner(.bottomLeft), false), (.corner(.bottomRight), false),
    ]

    private static func scale(_ charm: HungCharm, window: CGRect?) -> Double {
        StepAside.scale(of: charm, size: size, frontWindows: window.map { [$0] } ?? [])
    }

    // MARK: Which window is in front

    private static let main = CGRect(x: 0, y: 40, width: 1920, height: 950)
    /// A browser's suggestions under its address bar: a window of its own, in front of the main one.
    private static let popup = CGRect(x: 480, y: 90, width: 950, height: 450)
    private static let sheet = CGRect(x: 660, y: 68, width: 600, height: 400)
    /// A second document window, lower down in front of the main one.
    private static let document = CGRect(x: 400, y: 200, width: 900, height: 600)
    private static let palette = CGRect(x: 1700, y: 600, width: 400, height: 300)

    @Test func aPopupOrSheetBringsTheWindowItHangsFrom() {
        #expect(StepAside.frontWindows(of: [Self.popup, Self.main]) == [Self.popup, Self.main])
        #expect(StepAside.frontWindows(of: [Self.sheet, Self.popup, Self.main]) == [Self.sheet, Self.main])
        // The suggestions of a narrow window stick out of it.
        let narrow = CGRect(x: 0, y: 40, width: 600, height: 300)
        #expect(StepAside.frontWindows(of: [Self.popup, narrow]) == [Self.popup, narrow])
    }

    @Test func theChainFollowsEachWindowToTheOneItHangsFrom() {
        // The popup starts below the main window's toolbar, inside the sheet's.
        let sheet = CGRect(x: 400, y: 70, width: 900, height: 500)
        let popup = CGRect(x: 500, y: 140, width: 600, height: 300)
        #expect(StepAside.frontWindows(of: [popup, sheet, Self.main]) == [popup, sheet, Self.main])
    }

    @Test func cascadedWindowsAllMakeRoom() {
        let windows = (0..<3).reversed().map { step in
            CGRect(x: 22 * CGFloat(step), y: 40 + 22 * CGFloat(step), width: 1200, height: 800)
        }
        #expect(StepAside.frontWindows(of: windows) == windows)
    }

    @Test func aWindowThatHangsFromNoToolbarBehindItComesAlone() {
        #expect(StepAside.frontWindows(of: [Self.document, Self.main]) == [Self.document])
        #expect(StepAside.frontWindows(of: [Self.palette, Self.main]) == [Self.palette])
        #expect(StepAside.frontWindows(of: [Self.main, Self.popup]) == [Self.main])
        #expect(StepAside.frontWindows(of: [Self.main]) == [Self.main])
        let left = CGRect(x: 0, y: 40, width: 960, height: 950)
        let right = CGRect(x: 960, y: 40, width: 960, height: 950)
        #expect(StepAside.frontWindows(of: [left, right]) == [left])
        // A smaller window dragged against the menu bar, in front of a full one.
        let small = CGRect(x: 300, y: 40, width: 1000, height: 700)
        #expect(StepAside.frontWindows(of: [small, Self.main]) == [small])
    }

    @Test func anAppWithoutWindowsHasNoFrontWindows() {
        #expect(StepAside.frontWindows(of: []).isEmpty)
    }

    private static let hangingCases: [(CGRect, Bool)] = [
        (CGRect(x: 100, y: 41, width: 300, height: 200), true),
        (CGRect(x: 100, y: 40, width: 300, height: 200), false),
        (CGRect(x: 100, y: 40 + StepAside.toolbarDepth, width: 300, height: 200), true),
        (CGRect(x: 100, y: 40 + StepAside.toolbarDepth + 1, width: 300, height: 200), false),
        (CGRect(x: -300, y: 60, width: 301, height: 200), true),
        (CGRect(x: -300, y: 60, width: 300, height: 200), false),
        (CGRect(x: 999, y: 60, width: 300, height: 200), true),
        (CGRect(x: 1000, y: 60, width: 300, height: 200), false),
    ]

    @Test(arguments: hangingCases)
    func aWindowHangsFromTheToolbarWhenItStartsInItAndOverlapsTheOwner(window: CGRect, hangs: Bool) {
        let owner = CGRect(x: 0, y: 40, width: 1000, height: 800)
        #expect(StepAside.hangs(window, fromToolbarOf: owner) == hangs)
    }

    @Test func popupsInFrontOfAWindowLeadBackToIt() {
        forAll(seed: 3) { random in
            let main = CGRect(
                x: random.double(0...800), y: random.double(0...300), width: random.double(300...1900),
                height: random.double(300...1000))
            let popups = (0..<random.int(0...4)).map { _ in
                CGRect(
                    x: random.double(main.minX - 200...main.maxX - 1),
                    y: main.minY + random.double(1...StepAside.toolbarDepth), width: random.double(201...900),
                    height: random.double(60...500))
            }
            // A window of its own, starting below the toolbars of the main window and of every popup.
            let document =
                random.bool()
                ? CGRect(
                    x: random.double(0...1500), y: main.minY + 2 * StepAside.toolbarDepth + random.double(1...300),
                    width: random.double(100...900), height: random.double(60...600))
                : nil
            return (main, popups, document)
        } holds: { main, popups, document in
            let front = StepAside.frontWindows(of: (document.map { [$0] } ?? []) + popups + [main])
            guard let document else { return front.first == popups.first ?? main && front.last == main }
            return front == [document]
        }
    }

    // MARK: The toolbar of the front window

    @Test func aCharmOverTheToolbarOfAnyFrontWindowShrinks() {
        let charm = Self.hanging(at: CGPoint(x: 500, y: 10))
        let elsewhere = CGRect(x: 0, y: 400, width: 300, height: 300)
        let window = CGRect(x: 0, y: 0, width: 1000, height: 800)
        let scale = StepAside.scale(of: charm, size: Self.size, frontWindows: [elsewhere, window])
        #expect(scale == StepAside.shrunk)
        #expect(StepAside.scale(of: charm, size: Self.size, frontWindows: [elsewhere]) == 1)
    }

    @Test func aCharmOverTheToolbarShrinks() {
        let window = CGRect(x: 0, y: 0, width: 1000, height: 800)
        #expect(Self.scale(Self.hanging(at: CGPoint(x: 500, y: 10)), window: window) == StepAside.shrunk)
    }

    @Test func aLightKeepsItsSizeOverTheToolbar() {
        let window = CGRect(x: 0, y: 0, width: 1000, height: 800)
        #expect(Self.scale(Self.hanging(Self.bulb, at: CGPoint(x: 500, y: 10)), window: window) == 1)
    }

    @Test func withoutAFrontWindowNothingShrinks() {
        #expect(Self.scale(Self.hanging(at: CGPoint(x: 500, y: 10)), window: nil) == 1)
    }

    /// The body ends at `anchor.y + size`, so a window whose toolbar starts just below it leaves the charm alone.
    @Test(arguments: toolbarTops)
    func theToolbarReachesItsDepthBelowTheTopOfTheWindow(top: CGFloat, shrinks: Bool) {
        // The window starts right of the strip, so only the toolbar counts.
        let window = CGRect(x: 300, y: top, width: 600, height: 800)
        let scale = Self.scale(Self.hanging(at: CGPoint(x: 500, y: 10)), window: window)
        #expect(scale == (shrinks ? StepAside.shrunk : 1))
    }

    /// The body covers `anchor.x ± size / 2`, so the toolbar ends where the window does.
    @Test(arguments: toolbarLefts)
    func theToolbarStartsAtTheLeftOfTheWindow(left: CGFloat, shrinks: Bool) {
        let window = CGRect(x: left, y: 0, width: 600, height: 800)
        let scale = Self.scale(Self.hanging(at: CGPoint(x: 500, y: 10)), window: window)
        #expect(scale == (shrinks ? StepAside.shrunk : 1))
    }

    @Test(arguments: toolbarRights)
    func theToolbarEndsAtTheRightOfTheWindow(right: CGFloat, shrinks: Bool) {
        let window = CGRect(x: right - 600, y: 0, width: 600, height: 800)
        let scale = Self.scale(Self.hanging(at: CGPoint(x: 500, y: 10)), window: window)
        #expect(scale == (shrinks ? StepAside.shrunk : 1))
    }

    /// A charm on the left side, far below the toolbar, with its body from `x - size / 2` to `x + size / 2`.
    @Test(arguments: stripLefts)
    func theStripAlongTheLeftEdgeIsAsWideAsItShouldBe(left: CGFloat, shrinks: Bool) {
        let window = CGRect(x: left, y: 0, width: 600, height: 800)
        let scale = Self.scale(Self.hanging(at: CGPoint(x: 30, y: 400), on: .side(.left)), window: window)
        #expect(scale == (shrinks ? StepAside.shrunk : 1))
    }

    @Test(arguments: stripBottoms)
    func theStripEndsAtTheBottomOfTheWindow(bottom: CGFloat, shrinks: Bool) {
        // The body starts at 400. The window starts far above, so its toolbar is out of reach.
        let window = CGRect(x: 0, y: bottom - 300, width: 600, height: 300)
        let scale = Self.scale(Self.hanging(at: CGPoint(x: 30, y: 400), on: .side(.left)), window: window)
        #expect(scale == (shrinks ? StepAside.shrunk : 1))
    }

    @Test func everyCharmOfAGarlandShrinksExactlyWhenItsBodyOverlapsTheToolbarOrTheStrip() {
        let garland = GarlandPreset.classic.garland
        let screen = CGSize(width: 1440, height: 900)
        let layout = GarlandLayout(garland: garland, size: screen, charmSize: Self.size)
        forAll(seed: 7) { random in
            let x = random.double(-200...1200)
            let y = random.double(-200...800)
            let window = CGRect(x: x, y: y, width: random.double(100...1600), height: random.double(60...1000))
            return (window, random.pick(layout.charms))
        } holds: { window, charm in
            let center = charm.center(size: Self.size)
            let half = Self.size / 2
            func overlaps(minX: CGFloat, maxX: CGFloat, minY: CGFloat, maxY: CGFloat) -> Bool {
                center.x + half > minX && center.x - half < maxX && center.y + half > minY && center.y - half < maxY
            }
            let inTheWay =
                overlaps(
                    minX: window.minX, maxX: window.maxX, minY: window.minY,
                    maxY: window.minY + StepAside.toolbarDepth)
                || overlaps(
                    minX: window.minX, maxX: window.minX + StepAside.stripWidth, minY: window.minY,
                    maxY: window.maxY)
            let expected = inTheWay && !charm.charm.isLight ? StepAside.shrunk : 1
            return Self.scale(charm, window: window) == expected
        }
    }

    // MARK: Typing

    @Test(arguments: fadingSpots)
    func theTopAndLeftFadeWhileTheUserTypes(spot: Garland.Spot, fades: Bool) {
        let charm = Self.hanging(at: .zero, on: spot)
        let typing = StepAside.opacity(of: charm, secondsSinceKeyPress: StepAside.typingPause - 0.01)
        #expect(typing == (fades ? StepAside.seeThrough : 1))
        #expect(StepAside.opacity(of: charm, secondsSinceKeyPress: StepAside.typingPause) == 1)
    }

    /// ADR 0005: no light flashes more than twice a second, however the user types. A flash is a dip in the opacity:
    /// it falls and then rises again. Two dips are at least half a second apart.
    @Test func theTypingFadeNeverComesAndGoesTwiceASecond() {
        let charm = Self.hanging(at: CGPoint(x: 500, y: 10))
        let justOverThePause = StepAside.typingPause + 0.02
        forAll(
            seed: 5,
            edges: [
                Array(stride(from: 0, to: 20, by: justOverThePause)),
                Array(stride(from: 0, to: 20, by: 0.26)),
                [0, 0.1, 0.2],
            ]
        ) { random in
            var time = 0.0
            return (0..<random.int(1...40)).map { _ in
                time += random.pick([0.02, 0.1, 0.26, 0.5, 1, StepAside.typingPause, justOverThePause, 3])
                return time
            }
        } holds: { presses in
            var stepAside = StepAside()
            var last = stepAside.opacity
            var isFalling = false
            var dips: [Double] = []
            for frame in 0..<(60 * 30) {
                let time = Double(frame) / 60
                let lastPress = presses.last { $0 <= time }
                stepAside.advance(
                    by: 1.0 / 60, charm: charm, size: Self.size, frontWindows: [],
                    secondsSinceKeyPress: lastPress.map { time - $0 } ?? .infinity)
                if stepAside.opacity < last {
                    isFalling = true
                } else if stepAside.opacity > last, isFalling {
                    dips.append(time)
                    isFalling = false
                }
                last = stepAside.opacity
            }
            return zip(dips, dips.dropFirst()).allSatisfy { $1 - $0 >= 0.5 }
        }
    }

    // MARK: The change over time

    @Test func theSizeChangesGraduallyAndStopsAtItsTarget() {
        let charm = Self.hanging(at: CGPoint(x: 500, y: 10))
        let window = CGRect(x: 0, y: 0, width: 1000, height: 800)
        var stepAside = StepAside()
        stepAside.advance(
            by: StepAside.transition / 10, charm: charm, size: Self.size, frontWindows: [window],
            secondsSinceKeyPress: .infinity)
        #expect(abs(stepAside.scale - 0.9) < 1e-9)
        stepAside.advance(
            by: StepAside.transition, charm: charm, size: Self.size, frontWindows: [window],
            secondsSinceKeyPress: .infinity)
        #expect(stepAside.scale == StepAside.shrunk)
        stepAside.advance(
            by: StepAside.transition / 10, charm: charm, size: Self.size, frontWindows: [],
            secondsSinceKeyPress: .infinity)
        #expect(abs(stepAside.scale - (StepAside.shrunk + 0.1)) < 1e-9)
        stepAside.advance(
            by: StepAside.transition, charm: charm, size: Self.size, frontWindows: [], secondsSinceKeyPress: .infinity)
        #expect(stepAside.scale == 1)
    }

    @Test func theOpacityChangesGraduallyAndStopsAtItsTarget() {
        let charm = Self.hanging(at: CGPoint(x: 500, y: 10))
        var stepAside = StepAside()
        stepAside.advance(
            by: StepAside.transition / 10, charm: charm, size: Self.size, frontWindows: [], secondsSinceKeyPress: 0)
        #expect(abs(stepAside.opacity - 0.9) < 1e-9)
        #expect(stepAside.scale == 1)
        stepAside.advance(
            by: StepAside.transition, charm: charm, size: Self.size, frontWindows: [], secondsSinceKeyPress: 0)
        #expect(stepAside.opacity == StepAside.seeThrough)
        stepAside.advance(
            by: StepAside.transition, charm: charm, size: Self.size, frontWindows: [],
            secondsSinceKeyPress: .infinity)
        #expect(stepAside.opacity == 1)
    }

    @Test func theSizeAndOpacityNeverLeaveTheRangeBetweenSteppedAsideAndFull() {
        let layout = GarlandLayout(
            garland: GarlandPreset.classic.garland, size: CGSize(width: 1440, height: 900), charmSize: Self.size)
        forAll(seed: 11) { random in
            let window =
                random.bool(0.2)
                ? nil
                : CGRect(
                    x: random.double(-100...600), y: random.double(-100...400), width: random.double(100...1400),
                    height: random.double(60...900))
            let steps = (0..<random.int(1...30)).map { _ in
                (seconds: random.double(0...0.2), keyPress: random.pick([0, 1, StepAside.typingPause, .infinity]))
            }
            return (random.pick(layout.charms), window, steps)
        } holds: { charm, window, steps in
            var stepAside = StepAside()
            return steps.allSatisfy { step in
                stepAside.advance(
                    by: step.seconds, charm: charm, size: Self.size, frontWindows: window.map { [$0] } ?? [],
                    secondsSinceKeyPress: step.keyPress)
                return (StepAside.shrunk...1).contains(stepAside.scale)
                    && (StepAside.seeThrough...1).contains(stepAside.opacity)
            }
        }
    }
}
