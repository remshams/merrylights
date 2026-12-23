/// The village that the night show and the panel show.
public enum Village: Equatable, Sendable {
    /// With the big tree and Santa's sleigh.
    case christmas
    /// With the year in lights.
    case newYear(year: Int)
}
