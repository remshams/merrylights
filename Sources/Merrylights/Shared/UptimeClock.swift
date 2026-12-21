import Foundation

/// The clock of the fade preview and of the notes that other apps play. It only moves forward, also when the user
/// changes the time of the Mac.
nonisolated enum UptimeClock {
    static var now: Double { ProcessInfo.processInfo.systemUptime }
}
