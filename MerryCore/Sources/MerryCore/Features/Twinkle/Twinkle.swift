import Foundation

/// How the lights flash.
public enum TwinklePattern: String, CaseIterable, Codable, Sendable {
    case singAlong, twinkle, alternate, chase, wave, breathe, colorByColor, steady

    public var name: String {
        switch self {
        case .singAlong: "Sing along"
        case .twinkle: "Twinkle"
        case .alternate: "Back and forth"
        case .chase: "Chase"
        case .wave: "Wave"
        case .breathe: "Breathe"
        case .colorByColor: "Color by color"
        case .steady: "Always on"
        }
    }

    public var blurb: String {
        switch self {
        case .singAlong: "Each light has a note and glows when the music plays it. Twinkles while the music is off."
        case .twinkle: "Every light minds its own business."
        case .alternate: "Every second light, then the others. The 1995 original."
        case .chase: "Three lights on the run around your screen."
        case .wave: "A slow swell from corner to corner."
        case .breathe: "All together, in and out."
        case .colorByColor: "First the reds, then the greens, then the blues."
        case .steady: "No flashing at all."
        }
    }
}

/// A note of the music that is still fading.
public struct SungNote: Equatable, Sendable {
    public let pitch: Int
    /// Seconds since the note started.
    public let age: Double

    public init(pitch: Int, age: Double) {
        self.pitch = pitch
        self.age = age
    }
}

/// Computes how bright each light wants to be.
public struct Twinkle: Codable, Equatable, Sendable {
    /// Flashing above three times a second can trigger seizures, so no setting goes past two.
    static let fastestFlashesPerSecond = 2.0
    private static let slowestFlashesPerSecond = 0.25
    /// A light that is off still shows a little of its color.
    private static let ember = 0.08
    private static let singAlongLanes = 12
    /// A light needs half a second to fall to half its brightness. `ToneLights` leaves out repeats that come faster.
    private static let singAlongFade = 1.38

    public var pattern: TwinklePattern
    /// 0 is the slowest, 1 the fastest. Change it with `setTempo`, so that the pattern doesn't jump.
    public private(set) var tempo: Double
    /// Cycles that the changes of the tempo added to the pattern.
    private var shift = 0.0

    public init(pattern: TwinklePattern = .singAlong, tempo: Double = 0.35) {
        self.pattern = pattern
        self.tempo = tempo
    }

    /// Changes the tempo while the lights flash. The pattern goes on from the place it has reached at `date`. That place
    /// is part of the twinkle and not of a scene, so the lights of all screens stay together.
    public mutating func setTempo(_ tempo: Double, at date: Date) {
        let time = date.timeIntervalSinceReferenceDate
        let reached = cycles(at: time)
        self.tempo = tempo
        shift += reached - cycles(at: time)
    }

    private func cycles(at time: Double) -> Double { time * flashesPerSecond + shift }

    private var flashesPerSecond: Double {
        let tempo = min(max(tempo, 0), 1)
        return Self.slowestFlashesPerSecond + (Self.fastestFlashesPerSecond - Self.slowestFlashesPerSecond) * tempo
    }

    /// What the pattern wants from one light. `order` counts clockwise around the screen, `count` is the number of
    /// charms, and `notes` holds what the music sounds now, or nil while no music plays. `time` is on the clock of
    /// `setTempo`, in seconds since the reference date.
    public func signal(
        order: Int, of count: Int, variant: Int, at time: Double, notes: [SungNote]? = nil
    ) -> LightSignal {
        LightSignal(brightness(order: order, of: count, variant: variant, at: time, notes: notes))
    }

    private func brightness(order: Int, of count: Int, variant: Int, at time: Double, notes: [SungNote]?) -> Double {
        let cycles = cycles(at: time)
        switch pattern {
        case .steady:
            return 1
        case .singAlong:
            guard let notes else { return twinkling(order: order, cycles: cycles * 0.5) }
            return singing(order: order, notes: notes)
        case .twinkle:
            return twinkling(order: order, cycles: cycles)
        case .alternate:
            return Self.softSwitch(cycles + (order.isMultiple(of: 2) ? 0 : 0.5))
        case .chase:
            let distance = (Double(order % 8) / 8 - cycles / 2).truncatingRemainder(dividingBy: 1)
            let behind = distance <= 0 ? -distance : 1 - distance
            return max(Self.ember, 1 - behind * 2.2)
        case .wave:
            let position = Double(order) / Double(max(count, 1))
            return Self.swell(cycles / 2 - position * 3)
        case .breathe:
            return Self.swell(cycles / 3)
        case .colorByColor:
            let turn = Int((cycles / 1.5).rounded(.down))
            return variant % 3 == turn % 3 ? 1 : Self.ember
        }
    }

    private func twinkling(order: Int, cycles: Double) -> Double {
        let rate = 0.55 + 0.45 * scatter(order, 1)
        let wave = sin((cycles * rate + scatter(order, 2)) * 2 * .pi)
        return Self.ember + (1 - Self.ember) * min(1, max(0, 0.62 + wave * 0.75))
    }

    private func singing(order: Int, notes: [SungNote]) -> Double {
        // Neighbors get notes a fourth apart, so a melody jumps around the screen instead of crawling.
        let lane = (order * 5) % Self.singAlongLanes
        var level = Self.ember * 2
        for note in notes where note.pitch % Self.singAlongLanes == lane {
            level = max(level, exp(-note.age * Self.singAlongFade))
        }
        return min(level, 1)
    }

    /// On for half a cycle and off for the other half, with a short filament fade in between.
    private static func softSwitch(_ cycles: Double) -> Double {
        let phase = cycles - cycles.rounded(.down)
        let fade = 0.08
        let level: Double
        switch phase {
        case ..<fade: level = phase / fade
        case ..<0.5: level = 1
        case ..<(0.5 + fade): level = 1 - (phase - 0.5) / fade
        default: level = 0
        }
        return ember + (1 - ember) * level
    }

    private static func swell(_ cycles: Double) -> Double {
        ember + (1 - ember) * (0.5 - 0.5 * cos(cycles * 2 * .pi))
    }
}
