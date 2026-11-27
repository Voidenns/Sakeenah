import Foundation

public enum SharedStore {
    public static var defaults: UserDefaults {
        guard let group = Bundle.main.object(forInfoDictionaryKey: "SakeenahAppGroup") as? String,
              let defaults = UserDefaults(suiteName: group) else { return .standard }
        return defaults
    }
    public static func load<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
    public static func save<T: Encodable>(_ value: T, key: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        defaults.set(data, forKey: key)
    }
}
