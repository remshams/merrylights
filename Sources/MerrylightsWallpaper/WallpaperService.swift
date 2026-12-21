import Foundation
import IOSurface

/// Carries a value of macOS's private types, or a reply, to the main thread. Nobody else touches it meanwhile.
nonisolated private struct Handover<Value>: @unchecked Sendable { let value: Value }

/// Answers the requests of the wallpaper agent. They arrive on a background thread.
nonisolated final class WallpaperService: NSObject, WallpaperExtensionXPCProtocol {
    /// The pictures macOS shows, by its own identifier. The agent opens and closes connections all the time, so they
    /// belong to all services.
    @MainActor private static var surfaces: [UUID: WallpaperSurface] = [:]
    @MainActor private static let look = UserLook { look in for surface in surfaces.values { surface.wear(look) } }

    /// Asks for the picture of one desktop.
    func acquire(withId identifier: Any?, request: Any?, reply: @escaping WallpaperAnswer) {
        let handover = Handover(value: (id: identifier, request: request, reply: reply))
        DispatchQueue.main.async {
            let (id, request, reply) = handover.value
            guard let uuid = PrivateValue.uuid(in: id) else { return reply(nil, CocoaError(.featureUnsupported)) }
            if Self.surfaces[uuid] == nil {
                Self.surfaces[uuid] = WallpaperSurface(
                    size: PrivateValue.find("size", in: request) as? CGSize ?? CGSize(width: 1920, height: 1080),
                    scale: PrivateValue.find("scaleFactor", in: request) as? CGFloat ?? 2,
                    display: PrivateValue.find("directDisplayID", in: request) as? UInt32, look: Self.look.current)
            }
            guard let surface = Self.surfaces[uuid], let answer = PrivateValue.remoteContext(surface.context.contextId)
            else { return reply(nil, CocoaError(.featureUnsupported)) }
            Self.present(surface, as: request)
            reply(answer, nil)
        }
    }

    /// Tells how a desktop is shown from now on, for example that the screen is locked.
    func update(withId identifier: Any?, request: Any?, reply: @escaping WallpaperDone) {
        let handover = Handover(value: (id: identifier, request: request, reply: reply))
        DispatchQueue.main.async {
            let (id, request, reply) = handover.value
            if let uuid = PrivateValue.uuid(in: id), let surface = Self.surfaces[uuid] {
                Self.present(surface, as: request)
            }
            reply(nil)
        }
    }

    func invalidate(withId identifier: Any?, reply: @escaping WallpaperDone) {
        let handover = Handover(value: (id: identifier, reply: reply))
        DispatchQueue.main.async {
            let (id, reply) = handover.value
            if let uuid = PrivateValue.uuid(in: id) { Self.surfaces.removeValue(forKey: uuid)?.close() }
            reply(nil)
        }
    }

    /// Asks for a still picture, for Mission Control and for the moment before the layers arrive.
    func snapshot(withId identifier: Any?, reply: @escaping WallpaperAnswer) {
        let handover = Handover(value: (id: identifier, reply: reply))
        DispatchQueue.main.async {
            let (id, reply) = handover.value
            let surface = PrivateValue.uuid(in: id).flatMap { Self.surfaces[$0] }
            reply(surface?.snapshot().flatMap(PrivateValue.snapshot), nil)
        }
    }

    @MainActor private static func present(_ surface: WallpaperSurface, as request: Any?) {
        guard let mode = PrivateValue.find("presentationMode", in: request).map(PrivateValue.caseName) else { return }
        WallpaperExtension.log.notice("Presentation mode \(mode, privacy: .public)")
        // While idle, the picture is the screen saver.
        surface.isAlive = ["locked", "idle"].contains(mode)
    }

    func provideSettingsViewModels(withContentTypes types: Any?, reply: @escaping WallpaperAnswer) {
        reply(SettingsEntry.answer(), nil)
    }

    func isChoiceDownloaded(with choice: Any?, reply: @escaping (NSNumber?, (any Error)?) -> Void) { reply(true, nil) }

    // MARK: Requests for things the night wallpaper doesn't have, such as downloads

    func addChoiceRequest(
        withChoiceRequest request: Any?, onBehalfOfProcess process: Any?, reply: @escaping WallpaperAnswer
    ) { reply(nil, CocoaError(.featureUnsupported)) }
    func removeChoiceRequest(withChoiceRequest request: Any?, reply: @escaping WallpaperDone) { reply(nil) }
    func selectedChoicesDidChange(for identifier: Any?, reply: @escaping WallpaperDone) { reply(nil) }
    func invokeContextMenuAction(withMenuItemID item: Any?, groupItemID group: Any?, reply: @escaping WallpaperDone) {
        reply(nil)
    }
    func download(withChoiceID choice: Any?, reply: @escaping WallpaperDone) -> Any? {
        reply(nil)
        return nil
    }
    func pauseDownload(for choice: Any?, reply: @escaping WallpaperDone) { reply(nil) }
    func cancelDownload(for choice: Any?, reply: @escaping WallpaperDone) { reply(nil) }
    func resumeDownload(for choice: Any?, reply: @escaping WallpaperDone) { reply(nil) }
    func removeDownload(for choice: Any?, reply: @escaping WallpaperDone) { reply(nil) }
    func migrateSelectedChoice(for choice: Any?, reply: @escaping WallpaperAnswer) { reply(choice, nil) }
    func migrate(from old: Any?, to new: Any?, reply: @escaping WallpaperDone) { reply(nil) }
    func skipShuffledContent(withId identifier: Any?, reply: @escaping WallpaperDone) { reply(nil) }
    func canSkipShuffledContent(withId identifier: Any?, reply: @escaping (Bool, (any Error)?) -> Void) {
        reply(false, nil)
    }
    func handleDebugRequest(for request: Any?, reply: @escaping WallpaperAnswer) {
        reply(nil, CocoaError(.featureUnsupported))
    }
    func handleNotification(withNamed name: Any?, reply: @escaping WallpaperDone) { reply(nil) }
}
