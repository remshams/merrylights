import Foundation

/// The wallpaper extension inside the app, which macOS runs to draw the night wallpaper.
struct NightWallpaperExtension {
    let bundle: URL
    /// The name macOS knows the extension by.
    let identifier: String

    init?(at url: URL) {
        guard let identifier = Bundle(url: url)?.bundleIdentifier else { return nil }
        bundle = url
        self.identifier = identifier
    }

    /// Nil in a build without the extension.
    static let embedded = NightWallpaperExtension(
        at: Bundle.main.bundleURL.appending(path: "Contents/Extensions/MerrylightsWallpaper.appex"))
}
