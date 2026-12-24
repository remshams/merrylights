import MerryCore

/// How a surprise that the user stopped goes away. The show stands still meanwhile. Its figures crumble into snow, the
/// sky fades, and the garland gets its light back.
struct Farewell {
    /// Seconds until the figures are gone and only their flakes are left.
    private static let figures = 0.16
    /// Seconds in which something fades that doesn't crumble, such as the sky.
    private static let fade = 0.4

    /// Seconds since the stop.
    let age: Double
    /// True when figures crumble. Without figures and with Reduce Motion, everything only fades.
    let crumbles: Bool

    /// The opacity of what the show draws in front of the garland.
    var stageOpacity: Double { 1 - StageSet.ease(0, crumbles ? Self.figures : Self.fade, at: age) }
    var skyOpacity: Double { 1 - StageSet.ease(0, Self.fade, at: age) }
    /// 0 leaves the light to the show, 1 has all of it back.
    var recovery: Double { StageSet.ease(0, Performance.farewell, at: age) }
}
