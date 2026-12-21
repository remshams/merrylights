import Foundation
import IOSurface
import ObjectiveC

/// Reads and makes values of macOS's private wallpaper types. Adapted from Phosphene, see `PrivateWallpaper.h`.
nonisolated enum PrivateValue {
    private static let depth = 8

    /// The first property with this name, however deep it is.
    static func find(_ name: String, in value: Any?, depth: Int = depth) -> Any? {
        guard let value, depth > 0 else { return nil }
        for child in Mirror(reflecting: value).children {
            if child.label == name { return child.value }
            if let found = find(name, in: child.value, depth: depth - 1) { return found }
        }
        return nil
    }

    static func uuid(in value: Any?, depth: Int = depth) -> UUID? {
        guard let value, depth > 0 else { return nil }
        if let uuid = value as? UUID { return uuid }
        return Mirror(reflecting: value).children.lazy.compactMap { uuid(in: $0.value, depth: depth - 1) }.first
    }

    /// `locked` for both `.locked` and `.locked(something)`.
    static func caseName(_ value: Any) -> String {
        let mirror = Mirror(reflecting: value)
        return (mirror.displayStyle == .enum ? mirror.children.first?.label : nil) ?? String(describing: value)
    }

    static func remoteContext(_ id: UInt32) -> AnyObject? {
        make("WallpaperRemoteContextXPC", field: "box", holding: id)
    }

    static func snapshot(_ picture: IOSurface) -> AnyObject? {
        let reference = Unmanaged.passUnretained(picture)
        guard let snapshot = make("WallpaperSnapshotXPC", field: "rawValue", holding: reference.toOpaque()) else {
            return nil
        }
        // The snapshot owns its picture and releases it.
        _ = reference.retain()
        return snapshot
    }

    /// An object of a class that offers no initializer. Nil when the field isn't there or too small for the value, so a
    /// new macOS can't make this write past the object.
    private static func make<Value: BitwiseCopyable>(_ name: String, field: String, holding value: Value) -> AnyObject?
    {
        guard let type = NSClassFromString(name), let place = class_getInstanceVariable(type, field),
            ivar_getOffset(place) + MemoryLayout<Value>.size <= class_getInstanceSize(type),
            let object = class_createInstance(type, 0) as AnyObject?
        else {
            WallpaperExtension.log.error("\(name, privacy: .public) isn't what it was")
            return nil
        }
        Unmanaged.passUnretained(object).toOpaque().storeBytes(
            of: value, toByteOffset: ivar_getOffset(place), as: Value.self)
        return object
    }
}
