import Foundation

/// The wallpaper extension inside the app, which macOS runs to draw the night wallpaper.
struct NightWallpaperExtension {
    let bundle: URL
    /// The name macOS knows the extension by.
    let identifier: String

    /// Nil in a build without the extension.
    static let embedded = NightWallpaperExtension()

    private init?() {
        bundle = Bundle.main.bundleURL.appending(path: "Contents/Extensions/MerrylightsWallpaper.appex")
        guard let identifier = Bundle(url: bundle)?.bundleIdentifier else { return nil }
        self.identifier = identifier
    }
}
