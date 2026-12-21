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
}
