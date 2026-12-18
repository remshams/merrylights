import Foundation

/// Keeps the settings and files of a test run apart from the user's.
///
/// `Merrylights --isolated <name>` keeps its settings in the defaults domain `<bundle id>.isolated.<name>` and its files
/// in `Application Support/Merrylights Isolated/<name>`. The end-to-end tests launch the app this way, because the build
/// they test has the bundle identifier of the installed app.
enum Isolation {
    static let name: String? = {
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: "--isolated"), arguments.count > index + 1 else { return nil }
        return arguments[index + 1]
    }()

    static let defaults: UserDefaults =
        name.flatMap { UserDefaults(suiteName: "\(domain).isolated.\($0)") } ?? .standard

    /// The app's folder in Application Support.
    static var folder: String { name.map { "Merrylights Isolated/\($0)" } ?? "Merrylights" }

    private static var domain: String { Bundle.main.bundleIdentifier ?? "dev.remshams.merrylights" }
}
