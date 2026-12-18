import Foundation
import Security

/// Minimal Keychain wrapper for on-device secrets: the privacy-space PIN hash and its switches.
/// Everything is stored with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` and never leaves the phone.
final class KeychainStore {
    private let service: String
    private let account = "snapbox.privacy"

    init(service: String) {
        self.service = service
    }

    private func baseQuery(for key: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: "\(account).\(key)"
        ]
    }

    func data(for key: String) -> Data? {
        var query = baseQuery(for: key)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else { return nil }
        return data
    }

    func set(_ data: Data, for key: String) {
        let query = baseQuery(for: key)
        let valueAttributes: [String: Any] = [
            kSecValueData as String: data
        ]

        let status = SecItemUpdate(query as CFDictionary, valueAttributes as CFDictionary)
        if status == errSecItemNotFound {
            var add = query
            add[kSecValueData as String] = data
            add[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            SecItemAdd(add as CFDictionary, nil)
        }
    }

    func set(_ string: String, for key: String) {
        if let data = string.data(using: .utf8) {
            set(data, for: key)
        }
    }

    func string(for key: String) -> String? {
        guard let data = data(for: key) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func remove(_ key: String) {
        SecItemDelete(baseQuery(for: key) as CFDictionary)
    }
}
