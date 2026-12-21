import Foundation

/// Starts a launch with the settings and files of a new user.
///
/// `Merrylights --isolated <name>` keeps its settings in the defaults domain `<bundle id>.isolated.<name>` and its files
/// in `Application Support/Merrylights Isolated/<name>`. The end-to-end tests give each launch a new name, so no test
/// sees what another one changed, and none sees the files of the user's own copy. Only the wallpaper is shared, see
/// `AppFolder`.
nonisolated enum Isolation {
    private static let name: String? = {
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: "--isolated"), arguments.count > index + 1 else { return nil }
        return arguments[index + 1]
    }()

    nonisolated(unsafe) static let defaults: UserDefaults =
        name.flatMap { UserDefaults(suiteName: "\(domain).isolated.\($0)") } ?? .standard

    /// The app's folder in Application Support.
    static var folder: String { name.map { "Merrylights Isolated/\($0)" } ?? sharedFolder }
    static let sharedFolder = "Merrylights"

    private static var domain: String { Bundle.main.bundleIdentifier ?? "Merrylights" }
}
