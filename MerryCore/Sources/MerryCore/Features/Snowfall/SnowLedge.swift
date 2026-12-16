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

/// A level stretch that snow settles on: the visible part of a window's top edge, or the ground.
public struct SnowLedge: Equatable, Sendable {
    public struct ID: Hashable, Sendable {
        let window: Int
        let part: Int
    }

    private static let shortest: CGFloat = 40
    /// Snow on a window this close to the top would cover the menu bar and the garland.
    private static let topClearance: CGFloat = 60

    public let id: ID
    public let left: CGFloat
    public let right: CGFloat
    public let y: CGFloat
    public let deepest: CGFloat

    static func ground(size: CGSize) -> SnowLedge {
        SnowLedge(id: ID(window: -1, part: 0), left: 0, right: size.width, y: size.height, deepest: 30)
    }

    /// The parts of each window's top edge that no window in front of it covers. `windows` runs front to back.
    /// `origin` is the top left of the screen in the coordinates of the windows.
    public static func ledges(
        of windows: [DesktopWindow], in size: CGSize, at origin: CGPoint = .zero
    ) -> [SnowLedge] {
        let windows = windows.map {
            DesktopWindow(id: $0.id, frame: $0.frame.offsetBy(dx: -origin.x, dy: -origin.y))
        }
        var result: [SnowLedge] = []
        for (index, window) in windows.enumerated() {
            let y = window.frame.minY
            guard y > topClearance, y < size.height - shortest else { continue }
            var open = [(max(0, window.frame.minX), min(size.width, window.frame.maxX))]
            for front in windows[..<index] where front.frame.minY <= y && front.frame.maxY > y {
                open = open.flatMap { left, right in
                    [(left, min(right, front.frame.minX)), (max(left, front.frame.maxX), right)]
                }
            }
            for (part, stretch) in open.filter({ $0.1 - $0.0 >= shortest }).enumerated() {
                result.append(
                    SnowLedge(
                        id: ID(window: window.id, part: part), left: stretch.0, right: stretch.1, y: y, deepest: 13))
            }
        }
        return result
    }
}

/// Snow that has settled on a ledge, as a height per column.
public struct SnowDrift: Equatable, Sendable {
    static let columnWidth: CGFloat = 6

    public private(set) var ledge: SnowLedge
    public private(set) var heights: [CGFloat]

    init(ledge: SnowLedge) {
        self.ledge = ledge
        heights = Array(repeating: 0, count: max(2, Int((ledge.right - ledge.left) / Self.columnWidth) + 1))
    }

    public var isEmpty: Bool { heights.allSatisfy { $0 < 0.3 } }

    /// The outline of the snow from left to right.
    var surface: [CGPoint] {
        let step = (ledge.right - ledge.left) / CGFloat(heights.count - 1)
        return heights.enumerated().map { CGPoint(x: ledge.left + CGFloat($0) * step, y: ledge.y - $1) }
    }

    func height(at x: CGFloat) -> CGFloat? {
        guard x >= ledge.left, x <= ledge.right else { return nil }
        return heights[min(heights.count - 1, Int((x - ledge.left) / Self.columnWidth))]
    }

    mutating func settle(_ amount: CGFloat, at x: CGFloat) {
        let column = min(heights.count - 1, max(0, Int((x - ledge.left) / Self.columnWidth)))
        for offset in -2...2 where heights.indices.contains(column + offset) {
            let share = amount * [0.4, 0.2, 0.1][abs(offset)]
            // Snow thins out toward the ends of a ledge instead of standing there as a wall.
            let toEnd = CGFloat(min(column + offset, heights.count - 1 - column - offset)) * 2.2 + 1
            heights[column + offset] = min(heights[column + offset] + share, min(ledge.deepest, toEnd))
        }
        slide(around: column)
    }

    /// Moves snow from a steep column to its lower neighbor.
    private mutating func slide(around column: Int) {
        let steepest: CGFloat = 2.5
        for index in max(1, column - 3)...min(heights.count - 1, column + 3) {
            let difference = heights[index] - heights[index - 1]
            guard abs(difference) > steepest else { continue }
            let moved = (abs(difference) - steepest) / 2 * (difference > 0 ? 1 : -1)
            heights[index] -= moved
            heights[index - 1] += moved
        }
    }

    mutating func melt(by factor: CGFloat) {
        for index in heights.indices { heights[index] *= factor }
    }
}
