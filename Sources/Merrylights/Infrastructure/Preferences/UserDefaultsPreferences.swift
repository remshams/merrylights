import Foundation
import MerryCore

final class UserDefaultsPreferences: PreferenceStorage {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    func data(for key: String) -> Data? { defaults.data(forKey: key) }
    func set(_ data: Data, for key: String) { defaults.set(data, forKey: key) }
}
