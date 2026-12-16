import Foundation

/// Where the stores keep their settings. The app backs it with `UserDefaults`, tests with a dictionary.
@MainActor
public protocol PreferenceStorage: AnyObject {
    func data(for key: String) -> Data?
    func set(_ data: Data, for key: String)
}

extension PreferenceStorage {
    /// Reads a setting. A missing or unreadable value gives `fallback`. A field that an older version didn't save
    /// yet comes from `fallback` too, so a new setting doesn't erase the others.
    ///
    /// A field that is nil isn't saved, so it would come back as its default.
    func load<Value: Codable>(_ key: String, fallback: Value) -> Value {
        assert(
            Mirror(reflecting: fallback).children.allSatisfy { Mirror(reflecting: $0.value).displayStyle != .optional },
            "\(Value.self) has an optional field, and nil isn't saved. Give it a value that means none, like the 0 in NightShowStore.Settings."
        )
        guard let data = data(for: key) else { return fallback }
        return (try? JSONDecoder().decode(Value.self, from: Self.complete(data, with: fallback))) ?? fallback
    }

    private static func complete(_ data: Data, with fallback: some Encodable) throws -> Data {
        guard let saved = try JSONSerialization.jsonObject(with: data, options: .fragmentsAllowed) as? [String: Any],
            let defaults = try JSONSerialization.jsonObject(
                with: JSONEncoder().encode(fallback), options: .fragmentsAllowed) as? [String: Any]
        else { return data }
        return try JSONSerialization.data(withJSONObject: defaults.merging(saved) { _, saved in saved })
    }

    func save<Value: Encodable>(_ value: Value, for key: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        set(data, for: key)
    }
}

/// Keeps settings in memory, for tests and snapshots.
public final class InMemoryPreferences: PreferenceStorage {
    private var values: [String: Data] = [:]

    public init() {}

    public func data(for key: String) -> Data? { values[key] }
    public func set(_ data: Data, for key: String) { values[key] = data }
}
