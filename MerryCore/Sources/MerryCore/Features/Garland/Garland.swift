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

    public var isBare: Bool { corners.isEmpty && sides.values.allSatisfy(\.isEmpty) }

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

    /// Adds a charm to the end of a side's pattern, or puts it in a corner in place of the one there.
    /// Returns false when the side is full.
    @discardableResult
    public mutating func hang(_ charm: Charm, at spot: Spot) -> Bool {
        guard hasRoom(at: spot) else { return false }
        switch spot {
        case .side(let side): sides[side, default: []].append(charm)
        case .corner(let corner): corners[corner] = charm
        }
        return true
    }

    public mutating func takeDown(at spot: Spot, index: Int = 0) {
        switch spot {
        case .side(let side):
            guard pattern(on: side).indices.contains(index) else { return }
            sides[side]?.remove(at: index)
        case .corner(let corner):
            corners[corner] = nil
        }
    }

    /// Takes down every copy of a charm, for example when the user deletes a picture of their own.
    public mutating func takeDownAll(_ charm: Charm) {
        sides = sides.mapValues { $0.filter { $0 != charm } }
        corners = corners.filter { $0.value != charm }
    }
}
