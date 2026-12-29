/// What the other apps do with the sound of the Mac.
public struct OtherApps: Sendable {
    public var arePlaying: Bool
    /// True during most calls, and while the user records.
    public var useMicrophone: Bool
    /// The tap would still hear the apps.
    public var isMacMuted: Bool

    public init(arePlaying: Bool, useMicrophone: Bool, isMacMuted: Bool) {
        self.arePlaying = arePlaying
        self.useMicrophone = useMicrophone
        self.isMacMuted = isMacMuted
    }

    /// A process that only taps the sound of the Mac records without an input device. That is no call. When macOS can't
    /// name the devices, it may be one.
    public static func usesMicrophone(isRecording: Bool, inputDevices: @autoclosure () -> Int?) -> Bool {
        isRecording && inputDevices() != 0
    }
}

/// The sound that the Mac plays.
@MainActor
public protocol SystemAudio: AnyObject {
    /// Who macOS gives the permission to. With another value, macOS has forgotten the permission and would ask again.
    var permissionHolder: String { get }
    /// Starts to listen. macOS asks the user for the permission unless it knows their answer. Without the permission,
    /// everything seems to work but stays silent. `onAnswer` runs once macOS has an answer, whatever it is, and at once
    /// when it already knew. `onTones` gets the tones that start, from 0 for C to 11 for B, with the system uptime.
    /// `onFailure` runs when macOS can't share its sound now, which may change later without another start. After
    /// `stop`, only `onAnswer` still runs, because the question stays open.
    func start(
        onAnswer: @escaping @MainActor () -> Void, onTones: @escaping @MainActor (Set<Int>, Double) -> Void,
        onFailure: @escaping @MainActor () -> Void
    )
    func stop()
    /// Reports once what the other apps do. This needs no permission and works without `start`. While macOS asks for the
    /// permission, the report waits for the user's answer. Before `start` and after `stop`, a report that no app plays
    /// says nothing about microphones and a muted Mac, because then they make no difference.
    func checkOtherApps(report: @escaping @MainActor (OtherApps) -> Void)
}
