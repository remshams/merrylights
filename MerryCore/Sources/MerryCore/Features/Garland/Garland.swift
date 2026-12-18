/// The arrangement of charms around a screen: a repeating pattern per side and one charm per corner.
public struct Garland: Codable, Equatable, Sendable {
    public enum Side: String, CaseIterable, Codable, Sendable {
        case top, right, bottom, left

        /// The number of different charms a side's pattern holds. The 1995 Bulb Factory stopped at 6 and 4.
        public var capacity: Int {
            switch self {
            case .top, .bottom: 8
            case .left, .right: 5
            }
        }

        public var isHorizontal: Bool { self == .top || self == .bottom }
    }

    public enum Corner: String, CaseIterable, Codable, Sendable {
        case topLeft, topRight, bottomRight, bottomLeft

        /// The two sides that meet in the corner.
        var sides: (horizontal: Side, vertical: Side) {
            switch self {
            case .topLeft: (.top, .left)
            case .topRight: (.top, .right)
            case .bottomRight: (.bottom, .right)
            case .bottomLeft: (.bottom, .left)
            }
        }
    }

    /// A box in the workshop that charms can be dropped on.
    public enum Spot: Hashable, Sendable {
        case side(Side)
        case corner(Corner)
    }

    private var sides: [Side: [Charm]]
    private var corners: [Corner: Charm]

    public init(
        top: [Charm] = [], right: [Charm] = [], bottom: [Charm] = [], left: [Charm] = [], corners: [Corner: Charm] = [:]
    ) {
        sides = [:]
        self.corners = corners
        for (side, charms) in [(Side.top, top), (.right, right), (.bottom, bottom), (.left, left)] {
            sides[side] = Array(charms.prefix(side.capacity))
        }
    }

    public func pattern(on side: Side) -> [Charm] { sides[side] ?? [] }
    public func charm(in corner: Corner) -> Charm? { corners[corner] }

    public func charms(at spot: Spot) -> [Charm] {
        switch spot {
        case .side(let side): pattern(on: side)
        case .corner(let corner): charm(in: corner).map { [$0] } ?? []
        }
    }

    public func hasRoom(at spot: Spot) -> Bool {
        switch spot {
        case .side(let side): pattern(on: side).count < side.capacity
        case .corner: true
        }
    }

    /// Adds a charm to a side's pattern, at a position or at the end, or puts it in a corner in place of the one
    /// there. Returns false when the side is full.
    @discardableResult
    public mutating func hang(_ charm: Charm, at spot: Spot, position: Int? = nil) -> Bool {
        guard hasRoom(at: spot) else { return false }
        switch spot {
        case .side(let side):
            let end = pattern(on: side).count
            sides[side, default: []].insert(charm, at: min(max(position ?? end, 0), end))
        case .corner(let corner): corners[corner] = charm
        }
        return true
    }

    /// Takes down a charm. Returns false when it no longer hangs there, for example after a drag that began before
    /// the garland changed.
    @discardableResult
    public mutating func takeDown(_ charm: Charm, at spot: Spot, index: Int) -> Bool {
        let charms = charms(at: spot)
        guard charms.indices.contains(index), charms[index] == charm else { return false }
        switch spot {
        case .side(let side): sides[side]?.remove(at: index)
        case .corner(let corner): corners[corner] = nil
        }
        return true
    }

    /// Moves a charm to another spot, or to another position on the same side. `position` counts the charms as they
    /// hang before the move. Returns false and changes nothing when there is no room or the charm is gone.
    public mutating func move(_ charm: Charm, from origin: Spot, index: Int, to spot: Spot, position: Int) -> Bool {
        var changed = self
        // Taken down first, so a charm can move within a full side.
        guard changed.takeDown(charm, at: origin, index: index) else { return false }
        let closesGap = origin == spot && index < position
        guard changed.hang(charm, at: spot, position: closesGap ? position - 1 : position) else { return false }
        self = changed
        return true
    }

    /// Takes down every copy of a charm, for example when the user deletes a picture of their own.
    mutating func takeDownAll(_ charm: Charm) {
        sides = sides.mapValues { $0.filter { $0 != charm } }
        corners = corners.filter { $0.value != charm }
    }
}
