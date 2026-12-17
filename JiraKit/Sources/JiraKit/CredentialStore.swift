import Foundation
import Security

public struct CredentialStore: Sendable {
    public struct KeychainError: Error { public let status: OSStatus }

    let service: String
    let accessGroup: String?

    public init(service: String = "com.local.jirawidget.k7q2x9", accessGroup: String? = nil) {
        self.service = service; self.accessGroup = accessGroup
    }

    private var baseQuery: [String: Any] {
        var q: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: "credentials",
        ]
        if let g = accessGroup {
            q[kSecAttrAccessGroup as String] = g
            q[kSecUseDataProtectionKeychain as String] = true
        }
        return q
    }

    public func save(_ c: Credentials) throws {
        let data = try JSONEncoder().encode(c)
        let update = SecItemUpdate(baseQuery as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if update == errSecSuccess { return }
        guard update == errSecItemNotFound else { throw KeychainError(status: update) }
        var add = baseQuery
        add[kSecValueData as String] = data
        let status = SecItemAdd(add as CFDictionary, nil)
        guard status == errSecSuccess else { throw KeychainError(status: status) }
    }

    public func load() -> Credentials? {
        var q = baseQuery
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var out: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
        return try? JSONDecoder().decode(Credentials.self, from: d)
    }

    public func clear() { SecItemDelete(baseQuery as CFDictionary) }
}
