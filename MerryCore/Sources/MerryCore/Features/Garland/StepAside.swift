import CoreGraphics

/// How a charm makes room for the user's work: it shrinks over the toolbars and left edges of the front windows and
/// fades at the top and left while the user types. Both change gradually, so nothing jumps when a window moves or a
/// key is pressed.
public struct StepAside: Equatable, Sendable {
    /// The opacity of a charm that stepped aside. Charms near the pointer fade to it too.
    public static let seeThrough = 0.16
    /// The size of a charm over a toolbar, compared with its usual size. About as big as a fairy light.
    static let shrunk = 0.4
    /// How far down from the top of a window its toolbar reaches, in points. Browsers keep tabs and the address bar there.
    static let toolbarDepth: CGFloat = 80
    /// How wide the strip along the left edge of a window is, in points. Sidebars and line numbers start there.
    static let stripWidth: CGFloat = 60
    /// How long the charms stay faded after the last key press, in seconds. Longer than the pause between two words,
    /// and long enough that the fade never comes and goes twice a second (ADR 0005).
    static let typingPause = 2.0
    /// How many seconds the size or the opacity takes to change by 1, the whole way from invisible to full.
    static let transition = 0.25

    public private(set) var scale = 1.0
    public private(set) var opacity = 1.0

    public init() {}

    /// The windows the charms make room for, from the windows of the app in front, front to back: the frontmost one,
    /// the window it hangs from, the window that one hangs from, and so on. A browser's suggestions and a sheet hang
    /// from the toolbar of their window. Windows that macOS cascades hang from each other too, so every toolbar in the
    /// cascade makes room. That costs a little garland, but the toolbar the user works in is always clear.
    public static func frontWindows(of appWindows: [CGRect]) -> [CGRect] {
        guard var current = appWindows.first else { return [] }
        var windows = [current]
        for window in appWindows.dropFirst() where hangs(current, fromToolbarOf: window) {
            windows.append(window)
            current = window
        }
        return windows
    }

    /// True when `window` starts below the top of `owner`, within its toolbar, and the two overlap horizontally.
    static func hangs(_ window: CGRect, fromToolbarOf owner: CGRect) -> Bool {
        window.minY > owner.minY && window.minY <= owner.minY + toolbarDepth
            && window.minX < owner.maxX && owner.minX < window.maxX
    }

    /// Moves the size and the opacity toward what the moment asks of the charm. `frontWindows` use the points of the
    /// garland's screen.
    public mutating func advance(
        by seconds: Double, charm: HungCharm, size: CGFloat, frontWindows: [CGRect], secondsSinceKeyPress: Double
    ) {
        let step = seconds / Self.transition
        scale = Self.approach(scale, Self.scale(of: charm, size: size, frontWindows: frontWindows), by: step)
        opacity = Self.approach(opacity, Self.opacity(of: charm, secondsSinceKeyPress: secondsSinceKeyPress), by: step)
    }

    /// Shrunk when the charm at rest overlaps the toolbar or the left strip of one of the front windows. Lights are
    /// small already and keep their size.
    static func scale(of charm: HungCharm, size: CGFloat, frontWindows: [CGRect]) -> Double {
        guard !charm.charm.isLight else { return 1 }
        let center = charm.center(size: size)
        let body = CGRect(x: center.x - size / 2, y: center.y - size / 2, width: size, height: size)
        let isInTheWay = frontWindows.contains { window in
            let toolbar = CGRect(x: window.minX, y: window.minY, width: window.width, height: Self.toolbarDepth)
            let strip = CGRect(x: window.minX, y: window.minY, width: Self.stripWidth, height: window.height)
            return body.intersects(toolbar) || body.intersects(strip)
        }
        return isInTheWay ? Self.shrunk : 1
    }

    /// See-through while the user types, for the charms at the top and on the left, where most text is.
    static func opacity(of charm: HungCharm, secondsSinceKeyPress: Double) -> Double {
        let isAtTopOrLeft =
            switch charm.spot {
            case .side(.top), .side(.left), .corner(.topLeft), .corner(.topRight): true
            default: false
            }
        return isAtTopOrLeft && secondsSinceKeyPress < Self.typingPause ? Self.seeThrough : 1
    }

    private static func approach(_ value: Double, _ target: Double, by step: Double) -> Double {
        value < target ? min(value + step, target) : max(value - step, target)
    }
}
