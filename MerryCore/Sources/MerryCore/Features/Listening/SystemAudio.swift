/// What the other apps do with the sound of the Mac.
public struct OtherApps: Equatable, Sendable {
    public var arePlaying: Bool
    /// True during most calls, and while the user records or dictates.
    public var useMicrophone: Bool
    /// True while the user has muted the Mac. The tap would still hear the apps.
    public var areMuted: Bool

    public init(arePlaying: Bool, useMicrophone: Bool, areMuted: Bool) {
        self.arePlaying = arePlaying
        self.useMicrophone = useMicrophone
        self.areMuted = areMuted
    }
}

/// The sound that the Mac plays.
@MainActor
public protocol SystemAudio: AnyObject {
    /// Who macOS gives the permission to. With another value, macOS has forgotten the permission and would ask again.
    var permissionHolder: String { get }
    /// Starts to listen. macOS asks the user for the permission unless it knows their answer. Without the permission,
    /// everything seems to work but stays silent. `onTones` gets the tones that start, from 0 for C to 11 for B, with
    /// the system uptime. `onFailure` runs when macOS can't share its sound now, which may
    /// change later without another start. No closure runs after `stop`.
    func start(onTones: @escaping @MainActor (Set<Int>, Double) -> Void, onFailure: @escaping @MainActor () -> Void)
    func stop()
    /// Reports once what the other apps do. This needs no permission and works without `start`. While macOS asks for the
    /// permission, the report waits for the user's answer.
    func checkOtherApps(report: @escaping @MainActor (OtherApps) -> Void)
}
