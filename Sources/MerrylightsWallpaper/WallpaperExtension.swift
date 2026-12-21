import ExtensionFoundation
import Foundation
import os

/// Draws the night wallpaper. macOS's wallpaper agent starts it and shows its layers behind the windows and on the lock
/// screen.
@main
final class WallpaperExtension: NSObject, AppExtension {
    nonisolated static let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "Merrylights", category: "wallpaper")

    required override init() {
        super.init()
        dlopen(
            "/System/Library/PrivateFrameworks/WallpaperExtensionKit.framework/WallpaperExtensionKit", RTLD_LAZY)
    }

    var configuration: some AppExtensionConfiguration { WallpaperConnection() }
}

/// Lets programs of macOS, such as the wallpaper agent, talk to a `WallpaperService`, and nobody else.
nonisolated struct WallpaperConnection: AppExtensionConfiguration {
    func accept(connection: NSXPCConnection) -> Bool {
        guard Self.isFromApple(connection) else { return false }
        connection.exportedInterface = Self.interface
        connection.exportedObject = WallpaperService()
        connection.resume()
        return true
    }

    /// `NSXPCConnection.setCodeSigningRequirement` would do, but it crashes on a connection of ExtensionKit.
    private static func isFromApple(_ connection: NSXPCConnection) -> Bool {
        guard connection.responds(to: NSSelectorFromString("auditToken")) else { return false }
        let token = withUnsafeBytes(of: connection.auditToken) { Data($0) }
        var code: SecCode?
        var requirement: SecRequirement?
        SecCodeCopyGuestWithAttributes(nil, [kSecGuestAttributeAudit: token] as CFDictionary, [], &code)
        SecRequirementCreateWithString("anchor apple" as CFString, [], &requirement)
        guard let code, let requirement else { return false }
        return SecCodeCheckValidity(code, [], requirement) == errSecSuccess
    }

    private static var interface: NSXPCInterface {
        let interface = NSXPCInterface(with: (any WallpaperExtensionXPCProtocol).self)
        let types =
            [
                "WallpaperIDXPC", "WallpaperCreationRequestXPC", "WallpaperUpdateRequestXPC",
                "WallpaperRemoteContextXPC", "WallpaperSnapshotXPC", "WallpaperContentTypeSetXPC",
                "WallpaperChoiceIDXPC", "WallpaperChoiceIDsXPC", "WallpaperExtensionChoiceRequestXPC",
                "WallpaperChoiceRequestAdditionResultXPC", "WallpaperDebugRequestXPC", "WallpaperDebugResponseXPC",
                "WallpaperMigrationVersionXPC", "WallpaperSettingsViewModelsXPC", "AuditTokenXPC",
            ].compactMap(NSClassFromString) + [
                NSString.self, NSNumber.self, NSData.self, NSArray.self, NSDictionary.self, NSURL.self, NSError.self,
            ]
        guard let classes = NSSet(array: types) as? Set<AnyHashable> else { return interface }
        typealias Service = WallpaperExtensionXPCProtocol
        func allow(_ selector: Selector, arguments: Int, answers: Bool = false) {
            for index in 0..<arguments {
                interface.setClasses(classes, for: selector, argumentIndex: index, ofReply: false)
            }
            if answers { interface.setClasses(classes, for: selector, argumentIndex: 0, ofReply: true) }
        }
        allow(#selector(Service.acquire(withId:request:reply:)), arguments: 2, answers: true)
        allow(#selector(Service.update(withId:request:reply:)), arguments: 2)
        allow(#selector(Service.invalidate(withId:reply:)), arguments: 1)
        allow(#selector(Service.snapshot(withId:reply:)), arguments: 1, answers: true)
        allow(#selector(Service.provideSettingsViewModels(withContentTypes:reply:)), arguments: 1, answers: true)
        allow(
            #selector(Service.addChoiceRequest(withChoiceRequest:onBehalfOfProcess:reply:)), arguments: 2,
            answers: true)
        allow(#selector(Service.removeChoiceRequest(withChoiceRequest:reply:)), arguments: 1)
        allow(#selector(Service.selectedChoicesDidChange(for:reply:)), arguments: 1)
        allow(#selector(Service.invokeContextMenuAction(withMenuItemID:groupItemID:reply:)), arguments: 2)
        allow(#selector(Service.isChoiceDownloaded(with:reply:)), arguments: 1)
        allow(#selector(Service.download(withChoiceID:reply:)), arguments: 1)
        allow(#selector(Service.pauseDownload(for:reply:)), arguments: 1)
        allow(#selector(Service.cancelDownload(for:reply:)), arguments: 1)
        allow(#selector(Service.resumeDownload(for:reply:)), arguments: 1)
        allow(#selector(Service.removeDownload(for:reply:)), arguments: 1)
        allow(#selector(Service.migrateSelectedChoice(for:reply:)), arguments: 1, answers: true)
        allow(#selector(Service.migrate(from:to:reply:)), arguments: 2)
        allow(#selector(Service.skipShuffledContent(withId:reply:)), arguments: 1)
        allow(#selector(Service.canSkipShuffledContent(withId:reply:)), arguments: 1)
        allow(#selector(Service.handleDebugRequest(for:reply:)), arguments: 1, answers: true)
        allow(#selector(Service.handleNotification(withNamed:reply:)), arguments: 1)
        return interface
    }
}
