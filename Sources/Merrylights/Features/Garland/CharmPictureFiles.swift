import CoreGraphics
import Foundation
import ImageIO
import MerryCore
import UniformTypeIdentifiers

/// Stores the user's pictures as small PNG files.
final class CharmPictureFiles: CharmPictures {
    enum Failure: LocalizedError {
        case notAPicture

        var errorDescription: String? { "That file isn't a picture." }
    }

    /// Enough for the largest charm on a Retina screen.
    private static let longestSide = 256

    func add(from source: URL, id: UUID) throws {
        let isScoped = source.startAccessingSecurityScopedResource()
        defer { if isScoped { source.stopAccessingSecurityScopedResource() } }
        guard let file = CGImageSourceCreateWithURL(source as CFURL, nil),
            let picture = CGImageSourceCreateThumbnailAtIndex(
                file, 0,
                [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceThumbnailMaxPixelSize: Self.longestSide,
                ] as CFDictionary)
        else { throw Failure.notAPicture }
        guard
            let target = CGImageDestinationCreateWithURL(
                try url(for: id) as CFURL, UTType.png.identifier as CFString, 1, nil)
        else { throw CocoaError(.fileWriteUnknown) }
        CGImageDestinationAddImage(target, picture, nil)
        guard CGImageDestinationFinalize(target) else { throw CocoaError(.fileWriteUnknown) }
    }

    func remove(_ id: UUID) {
        guard let url = try? url(for: id) else { return }
        try? FileManager.default.removeItem(at: url)
    }

    func picture(_ id: UUID) -> CGImage? {
        guard let url = try? url(for: id), let file = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(file, 0, nil)
    }

    private func url(for id: UUID) throws -> URL { try AppFolder.charms.url().appending(path: "\(id.uuidString).png") }
}
