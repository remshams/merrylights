import Foundation

/// The night wallpaper in System Settings, encoded the way macOS's private types are. The format is from Phosphene, see
/// `PrivateWallpaper.h`.
nonisolated enum SettingsEntry {
    private static let name = "Merrylights"

    static func answer() -> Any? {
        guard let picture = Bundle.main.url(forResource: "Thumbnail", withExtension: "png"),
            let provider = Bundle.main.bundleIdentifier
        else { return nil }
        let id = Choice.ID(id: "night", descriptor: .init(provider: provider, identifier: "night"))
        let choice = Choice(
            id: id, provider: provider, identifier: "night", name: name,
            localizedDescription: "A winter night that comes to life on the lock screen.",
            thumbnail: .image(url: picture))
        let item = Item(id: id, localizedName: name, thumbnail: .image(url: picture), choice: choice)
        let page = Page(groups: [Group(id: .init(id: "merrylights"), items: [item], localizedName: name)])
        return convert(Pages(desktop: page, screenSaver: page))
    }

    /// Writes our value to an archive and reads macOS's class of the same shape from it.
    private static func convert(_ pages: Pages) -> Any? {
        do {
            let data = try NSKeyedArchiver.archivedData(withRootObject: Archive(pages), requiringSecureCoding: false)
            let reader = try NSKeyedUnarchiver(forReadingFrom: data)
            reader.requiresSecureCoding = false
            reader.decodingFailurePolicy = .setErrorAndReturn
            reader.setClass(NSClassFromString("WallpaperSettingsViewModelsXPC"), forClassName: Archive.name)
            defer { reader.finishDecoding() }
            let answer = reader.decodeObject(forKey: NSKeyedArchiveRootObjectKey)
            if let error = reader.error { throw error }
            return answer
        } catch {
            WallpaperExtension.log.error("No entry for System Settings: \(error, privacy: .public)")
            return nil
        }
    }

    @objc(MerrylightsWallpaperSettings)
    private final class Archive: NSObject, NSCoding {
        static let name = "MerrylightsWallpaperSettings"
        private let pages: Pages

        init(_ pages: Pages) { self.pages = pages }
        required init?(coder: NSCoder) { nil }

        func encode(with coder: NSCoder) {
            guard let archiver = coder as? NSKeyedArchiver else { return }
            do { try archiver.encodeEncodable(pages, forKey: "WallpaperSettingsViewModels") } catch {
                archiver.failWithError(error)
            }
        }
    }

    private struct Name: Encodable { let id: String }
    private enum Nothing: Encodable { case none }
    private enum Badge: Encodable { case dynamic }
    private enum Refresh: Encodable { case `default` }
    private enum Thumbnail: Encodable { case image(url: URL) }

    private struct Choice: Encodable {
        struct ID: Encodable {
            struct Descriptor: Encodable {
                let provider: String
                let identifier: String
                var files: [URL] = []
                var configuration = Data()
            }
            let id: String
            let descriptor: Descriptor
        }
        let id: ID
        let provider: String
        let identifier: String
        let name: String
        let localizedDescription: String
        let thumbnail: Thumbnail
        var isDownloaded = true
        var options: [String] = []
    }

    private struct Item: Encodable {
        let id: Choice.ID
        let localizedName: String
        let thumbnail: Thumbnail
        let choice: Choice
        var contentBadge = Badge.dynamic
        var showInTopLevel = true
        var sortOrder = 0
        var disposability = Nothing.none
    }

    private struct Group: Encodable {
        let id: Name
        let items: [Item]
        let localizedName: String
        var disposability = Nothing.none
        var sortOrder = 0
        var shouldHideItemLabels = false
    }

    private struct Page: Encodable {
        let groups: [Group]
        var refreshPolicy = Refresh.default
        var isModificationDisabled = false
    }

    private struct Pages: Encodable {
        let desktop: Page
        let screenSaver: Page
    }
}
