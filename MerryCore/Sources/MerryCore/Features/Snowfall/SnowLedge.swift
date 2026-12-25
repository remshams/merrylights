import CoreGraphics

/// A window on the desktop, in points that count down from the top left.
public struct DesktopWindow: Equatable, Sendable {
    public let id: Int
    public let frame: CGRect

    public init(id: Int, frame: CGRect) {
        self.id = id
        self.frame = frame
    }
}

/// A stretch that snow settles on: a window's top edge, which bends down at both ends, or the level ground.
public struct SnowLedge: Equatable, Sendable {
    static let shortest: CGFloat = 40
    /// Snow on a window this close to the top would cover the menu bar and the garland.
    static let topClearance: CGFloat = 60
    /// The radius of a window's round corners. macOS 27 gives it to every window, whatever its style, and has no public
    /// way to ask for it.
    public static let windowCorner: CGFloat = 16
    /// How far down a round corner snow holds, as an angle from the top. Below, the edge is too steep.
    public static let steepestAngle: CGFloat = 1.08
    /// The part of a corner's radius, measured from the side of the window, where the edge is too steep.
    private static let steepPart = 1 - sin(steepestAngle)
    /// Stands for the ground, which is no window.
    static let ground = -1

    let window: Int
    public let left: CGFloat
    public let right: CGFloat
    public let y: CGFloat
    /// The lower side of the window.
    let bottom: CGFloat
    let deepest: CGFloat
    /// The stretches that show. Snow between them stays where it is, below another window.
    public let open: [ClosedRange<CGFloat>]

    static func ground(size: CGSize) -> SnowLedge {
        SnowLedge(
            window: ground, left: 0, right: size.width, y: size.height, bottom: size.height, deepest: 30,
            open: [0...size.width])
    }

    /// The radius of the round corners at both ends.
    public var corner: CGFloat { window == Self.ground ? 0 : Self.windowCorner }

    /// How far below `y` the edge is at `x`, because it bends down at a round corner.
    func drop(at x: CGFloat) -> CGFloat {
        let beyond = corner - min(corner, max(0, min(x - left, right - x)))
        return corner - (corner * corner - beyond * beyond).squareRoot()
    }

    /// False beside the ledge and at the ends of a window's edge, where snow slides off.
    func holds(_ x: CGFloat) -> Bool { min(x - left, right - x) >= corner * Self.steepPart }

    func shows(_ x: CGFloat) -> Bool { open.contains { $0.contains(x) } }

    /// True for a window that fills the screen, as it does in full screen.
    func fills(_ size: CGSize) -> Bool { left <= 0 && right >= size.width && y <= 0 }

    /// True for a window to the side of the screen. All slide there when their Space goes, and those on a neighbouring
    /// screen always lie there.
    func isBeside(_ size: CGSize) -> Bool { right <= 0 || left >= size.width }

    func isInPlace(of other: SnowLedge) -> Bool { left == other.left && right == other.right && y == other.y }

    func keepsCorner(of other: SnowLedge) -> Bool {
        (left == other.left || right == other.right) && (y == other.y || bottom == other.bottom)
    }

    /// The top edge of each window. `windows` runs front to back. `origin` is the top left of the screen in the
    /// coordinates of the windows. A window on another screen has a ledge too, of which nothing shows, because it isn't
    /// closed.
    public static func ledges(
        of windows: [DesktopWindow], in size: CGSize, at origin: CGPoint = .zero
    ) -> [SnowLedge] {
        let windows = windows.map {
            DesktopWindow(id: $0.id, frame: $0.frame.offsetBy(dx: -origin.x, dy: -origin.y))
        }
        return windows.enumerated().map { index, window in
            let frame = window.frame
            return SnowLedge(
                window: window.id, left: frame.minX, right: frame.maxX, y: frame.minY, bottom: frame.maxY,
                deepest: 13, open: open(frame, behind: windows[..<index], in: size))
        }
    }

    /// The parts of a window's top edge that no window in front covers.
    private static func open(
        _ frame: CGRect, behind windows: ArraySlice<DesktopWindow>, in size: CGSize
    ) -> [ClosedRange<CGFloat>] {
        let y = frame.minY
        guard y > topClearance, y < size.height - shortest else { return [] }
        let isLongEnough = { (piece: ClosedRange<CGFloat>) in piece.upperBound - piece.lowerBound >= shortest }
        var open = [(frame.minX...frame.maxX).clamped(to: 0...size.width)].filter(isLongEnough)
        // Each window cuts every piece in two, and one of them is often empty. Pieces never grow, so a short one goes at
        // once. Kept until the end, the pieces would double with every window.
        for front in windows where front.frame.minY <= y && front.frame.maxY > y {
            open = open.flatMap { piece in
                [piece.clamped(to: -.infinity...front.frame.minX), piece.clamped(to: front.frame.maxX ... .infinity)]
            }.filter(isLongEnough)
        }
        return open
    }
}
