import CoreGraphics

/// Snow that has settled on a ledge, as a height per column.
public struct SnowDrift: Equatable, Sendable {
    static let columnWidth: CGFloat = 6
    /// How much higher than falling snow a lump piles up.
    static let pile: CGFloat = 9
    /// What starts to fall further below the ledge than this passes behind the window.
    static let catches: CGFloat = 8
    /// How much higher than its neighbor a column of settled snow stands.
    private static let steepest: CGFloat = 2.5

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
        let x = ledge.left + CGFloat(column) * step
        return CGPoint(x: x + lead.dx, y: ledge.y + ledge.drop(at: x) - heights[column] + lead.dy)
    }

    /// Nil beside the ledge and where another window covers it.
    func height(at x: CGFloat) -> CGFloat? {
        ledge.shows(x) ? heights[column(at: x)] : nil
    }

    /// Where the surface of the snow at `x` is when something that fell from `start` to `end` has just reached it. Nil
    /// while it is above the snow, when it started too far below, and where the edge is too steep for snow.
    func reached(at x: CGFloat, from start: CGFloat, to end: CGFloat) -> CGFloat? {
        // Every flake asks in every frame, and nearly all are above the highest snow. `height(at:)` costs much more
        // than this comparison.
        guard end >= ledge.y - ledge.deepest - Self.pile, start < ledge.y + ledge.corner + Self.catches,
            ledge.holds(x), let height = height(at: x)
        else { return nil }
        let edge = ledge.y + ledge.drop(at: x)
        return start < edge + Self.catches && end >= edge - height ? edge - height : nil
    }

    func column(at x: CGFloat) -> Int {
        min(heights.count - 1, max(0, Int((x - ledge.left) / Self.columnWidth)))
    }

    /// Takes the snow along to where its window is now. Returns how far that is.
    mutating func follow(_ new: SnowLedge) -> CGVector {
        // A window that the user resizes keeps one side in place.
        let shift = CGVector(dx: keepsRightSide(new) ? 0 : new.left - ledge.left, dy: new.y - ledge.y)
        motion.move(by: shift)
        fit(new)
        return shift
    }

    /// Lies on a ledge of another size. When a user resizes a window, one corner stays in place, and so does as much of
    /// the snow as fits. Mission Control draws the whole window smaller, and the snow changes its width with it.
    mutating func fit(_ new: SnowLedge) {
        let count = Self.columns(of: new)
        if new.keepsCorner(of: ledge) {
            let bare = Array(repeating: CGFloat(0), count: max(0, count - heights.count))
            let old = heights
            heights = keepsRightSide(new) ? bare + old.suffix(count) : old.prefix(count) + bare
            if count < old.count {
                // The snow at the new end may have been in the middle, and deep. It gets as low as it was that close to
                // the old end. Snow that shrank with its window is steeper than the limit, and stays so.
                let end = Array(keepsRightSide(new) ? old.prefix(count) : old.suffix(count))
                for column in heights.indices {
                    heights[column] = min(heights[column], max(end[column], mostToEnd(column)))
                }
            }
        } else {
            heights = stretched(to: count)
        }
        ledge = new
    }

    private func stretched(to count: Int) -> [CGFloat] {
        (0..<count).map { column in
            let place = CGFloat(column * (heights.count - 1)) / CGFloat(count - 1)
            let (before, after) = (Int(place), Int(place.rounded(.up)))
            return heights[before] + (heights[after] - heights[before]) * (place - CGFloat(before))
        }
    }

    private func keepsRightSide(_ new: SnowLedge) -> Bool { new.right == ledge.right }

    /// `extra` lets the snow get deeper than the ledge usually allows.
    mutating func settle(_ amount: CGFloat, at x: CGFloat, extra: CGFloat = 0) {
        let column = column(at: x)
        for offset in -2...2 where heights.indices.contains(column + offset) {
            let share = amount * [0.4, 0.2, 0.1][abs(offset)]
            raise(column + offset, by: share, extra: extra)
        }
        slide(around: column)
    }

    /// Adds snow that fell evenly on the whole ledge.
    mutating func pile(_ height: CGFloat) {
        for column in heights.indices { raise(column, by: height) }
    }

    /// How high snow gets this close to an end of the ledge. It thins out there instead of standing as a wall.
    private func mostToEnd(_ column: Int) -> CGFloat { CGFloat(min(column, heights.count - 1 - column)) * 2.2 + 1 }

    private mutating func raise(_ column: Int, by height: CGFloat, extra: CGFloat = 0) {
        let deepest = max(heights[column], min(ledge.deepest + extra, mostToEnd(column)))
        heights[column] = min(heights[column] + height, deepest)
    }

    /// Moves snow from a steep column to its lower neighbor.
    private mutating func slide(around column: Int) {
        for index in max(1, column - 3)...min(heights.count - 1, column + 3) {
            let difference = heights[index] - heights[index - 1]
            guard abs(difference) > Self.steepest else { continue }
            let moved = (abs(difference) - Self.steepest) / 2 * (difference > 0 ? 1 : -1)
            heights[index] -= moved
            heights[index - 1] += moved
        }
    }

    mutating func melt(by factor: CGFloat) { melt(by: factor, in: heights.indices) }

    mutating func melt(by factor: CGFloat, in columns: Range<Int>) {
        for index in columns { heights[index] *= factor }
    }

    /// The columns between two places, in any order. Places beside the ledge count as its ends.
    func columns(from start: CGFloat, to end: CGFloat) -> Range<Int> {
        column(at: min(start, end))..<column(at: max(start, end)) + 1
    }

    /// True if there is enough snow to sweep. A few fresh flakes aren't.
    func isDeep(in columns: Range<Int>) -> Bool { heights[columns].contains { $0 > 2 } }

    /// Makes a column at least this high. One beside the ledge stays out.
    mutating func raise(_ column: Int, to height: CGFloat) {
        if heights.indices.contains(column) { heights[column] = max(heights[column], height) }
    }

    /// Lets cliffs and spikes near some columns sink until the snow has gentle slopes. `share` is how much of the way.
    mutating func slump(_ share: CGFloat, around columns: Range<Int>) {
        let old = heights
        for column in max(0, columns.lowerBound - 12)..<min(old.count, columns.upperBound + 12) {
            let neighbors = old[max(0, column - 1)...min(old.count - 1, column + 1)]
            let excess = old[column] - (neighbors.min() ?? 0) - Self.steepest
            if excess > 0 { heights[column] -= excess * share }
        }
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
