import Foundation

/// The clock of the fade preview. It only moves forward, also when the user changes the time of the Mac.
enum FadeClock {
    static var now: Double { ProcessInfo.processInfo.systemUptime }
}
