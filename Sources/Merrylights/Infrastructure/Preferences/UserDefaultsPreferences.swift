import Foundation
import MerryCore

final class UserDefaultsPreferences: PreferenceStorage {
    func data(for key: String) -> Data? { UserDefaults.standard.data(forKey: key) }
    func set(_ data: Data, for key: String) { UserDefaults.standard.set(data, forKey: key) }
}
