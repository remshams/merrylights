import Foundation

/// Where the stores keep their settings. The app backs it with `UserDefaults`, tests with a dictionary.
@MainActor
public protocol PreferenceStorage: AnyObject {
    func data(for key: String) -> Data?
    func set(_ data: Data, for key: String)
}

extension PreferenceStorage {
    /// Reads a setting. A missing value, or one that an older version wrote in another shape, gives `fallback`.
    func load<Value: Decodable>(_ key: String, fallback: Value) -> Value {
        guard let data = data(for: key) else { return fallback }
        return (try? JSONDecoder().decode(Value.self, from: data)) ?? fallback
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
