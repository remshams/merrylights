/// How bright something wants a light to be, from 0 to 1. Only `FlashLimit` turns it into a brightness to draw, so
/// nothing in the app can light a lamp past the limit.
public struct LightSignal: Equatable, Sendable {
    let brightness: Double

    public init(_ brightness: Double) { self.brightness = brightness }

    /// `power` is 0 for a power cut and 1 for a light that is as bright as it wants to be.
    public func dimmed(to power: Double) -> LightSignal { LightSignal(brightness * power) }

    /// For a light that is either on or off.
    public func switched(above threshold: Double) -> LightSignal { LightSignal(brightness > threshold ? 1 : 0) }
}

/// Keeps one light from flashing more than twice a second, whatever drives it: a pattern, music, a surprise, a garland
/// that takes over, a slider, or all of them together (ADR 0005).
///
/// A light that wants a third flash stays dark until the first of the three is long enough ago. Going dark is always
/// allowed.
public struct FlashLimit: Sendable {
    /// Nobody sees a smaller change.
    static let visibleChange = 0.1
    /// Seconds in which a light may start two flashes. It is a little shorter than a second, because the frames don't
    /// come at even times and a pattern with two flashes a second must pass untouched.
    public static let window = 0.9

    /// The brightness to draw.
    public private(set) var brightness: Double
    private var isRising = false
    /// The brightest point while the light rises, and the darkest one while it falls.
    private var turningPoint: Double
    /// Seconds since the last two flashes started.
    private var sinceLastFlash = Double.infinity
    private var sinceFlashBefore = Double.infinity

    /// A light that shows up. That is no flash, but when it gets brighter from here, that is the first one.
    public init(_ signal: LightSignal) {
        brightness = signal.brightness
        turningPoint = signal.brightness
    }

    /// Follows the signal as far as the limit allows. Call it once per frame.
    public mutating func follow(_ signal: LightSignal, after seconds: Double) {
        sinceLastFlash += seconds
        sinceFlashBefore += seconds
        brightness = signal.brightness
        if isRising {
            turningPoint = max(turningPoint, brightness)
            if brightness < turningPoint - Self.visibleChange { turn(at: brightness) }
            return
        }
        turningPoint = min(turningPoint, brightness)
        let brightest = turningPoint + Self.visibleChange
        guard brightness > brightest else { return }
        guard sinceFlashBefore >= Self.window else {
            brightness = brightest
            return
        }
        turn(at: brightness)
        sinceFlashBefore = sinceLastFlash
        sinceLastFlash = 0
    }

    private mutating func turn(at brightness: Double) {
        isRising.toggle()
        turningPoint = brightness
    }
}
