import Foundation
import MerryCore

final class UserDefaultsPreferences: PreferenceStorage {
    func data(for key: String) -> Data? { Isolation.defaults.data(forKey: key) }
    func set(_ data: Data, for key: String) { Isolation.defaults.set(data, forKey: key) }
}
