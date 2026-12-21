/// What the night wallpaper takes from the user's settings. The app hands it to the wallpaper extension, which can't read
/// the settings itself.
public struct NightWallpaperLook: Codable, Equatable, Sendable {
    public var greeting: String
    public var garland: Garland
    /// The edge length of a charm in points.
    public var charmSize: Double
    public var isRetro: Bool
    public var twinkle: Twinkle
    public var isSnowCalm: Bool

    /// Without arguments, the look of an app nobody changed.
    public init(
        greeting: String = NightShowStore.defaultGreeting, garland: Garland = GarlandPreset.classic.garland,
        charmSize: Double = GarlandStore.defaultSize, isRetro: Bool = false, twinkle: Twinkle = Twinkle(),
        isSnowCalm: Bool = false
    ) {
        self.greeting = greeting
        self.garland = garland
        self.charmSize = charmSize
        self.isRetro = isRetro
        self.twinkle = twinkle
        self.isSnowCalm = isSnowCalm
    }
}
