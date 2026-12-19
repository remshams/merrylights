import CoreGraphics

/// Snow that has settled on a ledge, as a height per column.
public struct SnowDrift: Equatable, Sendable {
    static let columnWidth: CGFloat = 6
    /// How much higher than falling snow a lump piles up.
    static let pile: CGFloat = 9

    public private(set) var ledge: SnowLedge
    public private(set) var heights: [CGFloat]
    var motion = WindowMotion()

    init(ledge: SnowLedge) {
        self.ledge = ledge
        heights = Array(repeating: 0, count: Self.columns(of: ledge))
    }

    private static func columns(of ledge: SnowLedge) -> Int {
        max(2, Int((ledge.right - ledge.left) / columnWidth) + 1)
    }

    public var isEmpty: Bool { heights.allSatisfy { $0 < 0.3 } }

    /// How far from its ledge to draw the snow of a moving window.
    public var lead: CGVector { motion.lead }

    /// The distance between two columns.
    public var step: CGFloat { (ledge.right - ledge.left) / CGFloat(heights.count - 1) }

    /// Where the surface of a column shows on the screen.
    func surface(_ column: Int) -> CGPoint {
        CGPoint(x: ledge.left + CGFloat(column) * step + lead.dx, y: ledge.y - heights[column] + lead.dy)
    }

    /// Nil beside the ledge and where another window covers it.
    func height(at x: CGFloat) -> CGFloat? {
        ledge.shows(x) ? heights[column(at: x)] : nil
    }

    private func column(at x: CGFloat) -> Int {
        min(heights.count - 1, max(0, Int((x - ledge.left) / Self.columnWidth)))
    }

    /// Takes the snow along to where its window is now. Returns how far that is.
    mutating func follow(_ new: SnowLedge) -> CGVector {
        // A window that changes its size keeps one side in place.
        let shift = CGVector(dx: keepsRightSide(new) ? 0 : new.left - ledge.left, dy: new.y - ledge.y)
        motion.move(by: shift)
        fit(new)
        return shift
    }

    /// Lies on a ledge of another size, with as much of its snow as fits.
    mutating func fit(_ new: SnowLedge) {
        let count = Self.columns(of: new)
        let bare = Array(repeating: CGFloat(0), count: max(0, count - heights.count))
        heights = keepsRightSide(new) ? bare + heights.suffix(count) : heights.prefix(count) + bare
        ledge = new
    }

    private func keepsRightSide(_ new: SnowLedge) -> Bool { new.right == ledge.right }

    /// `extra` lets the snow get deeper than the ledge usually allows.
    mutating func settle(_ amount: CGFloat, at x: CGFloat, extra: CGFloat = 0) {
        let column = column(at: x)
        for offset in -2...2 where heights.indices.contains(column + offset) {
            let share = amount * [0.4, 0.2, 0.1][abs(offset)]
            // Snow thins out toward the ends of a ledge instead of standing there as a wall.
            let toEnd = CGFloat(min(column + offset, heights.count - 1 - column - offset)) * 2.2 + 1
            let deepest = max(heights[column + offset], min(ledge.deepest + extra, toEnd))
            heights[column + offset] = min(heights[column + offset] + share, deepest)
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

    /// Takes a share of the snow off some columns. Returns how many square points that is.
    mutating func take(_ share: CGFloat, from columns: Range<Int>) -> CGFloat {
        var taken: CGFloat = 0
        for column in columns {
            taken += heights[column] * share
            heights[column] *= 1 - share
        }
        return taken * Self.columnWidth
    }

    /// Removes a layer too thin to look like snow.
    mutating func clearRemains() {
        for column in heights.indices where heights[column] < 2 { heights[column] = 0 }
    }
}
