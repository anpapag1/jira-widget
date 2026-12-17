import Foundation
import Security

/// Non-secret app settings shared between the app and the widget extension.
public struct Preferences: Codable, Equatable, Sendable {
    /// Raw name of the theme widgets use when they are set to "App default".
    public var defaultTheme: String?
    public init(defaultTheme: String? = nil) { self.defaultTheme = defaultTheme }
}

/// Same two backends as `CredentialStore`: a private file for the sideload build,
/// a Keychain item (shared through the access group) for the signed build.
public struct PreferencesStore: Sendable {
    let service: String
    let accessGroup: String?
    let file: URL?

    public init(service: String = "com.local.jirawidget.k7q2x9", accessGroup: String? = nil) {
        self.service = service; self.accessGroup = accessGroup; self.file = nil
    }

    public init(file: URL) {
        self.service = ""; self.accessGroup = nil; self.file = file
    }

    public static func settingsURL(besideCredentials credentials: URL) -> URL {
        credentials.deletingLastPathComponent().appendingPathComponent("settings.json")
    }

    public static func forBundle(_ bundle: Bundle = .main) -> PreferencesStore {
        if let c = CredentialStore.fileURL(forBackend: bundle.object(forInfoDictionaryKey: "CredentialBackend") as? String) {
            return PreferencesStore(file: settingsURL(besideCredentials: c))
        }
        return PreferencesStore(accessGroup: bundle.object(forInfoDictionaryKey: "KeychainGroup") as? String)
    }

    private var baseQuery: [String: Any] {
        var q: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: "preferences",
        ]
        if let g = accessGroup {
            q[kSecAttrAccessGroup as String] = g
            q[kSecUseDataProtectionKeychain as String] = true
        }
        return q
    }

    public func load() -> Preferences {
        let data: Data?
        if let file {
            data = try? Data(contentsOf: file)
        } else {
            var q = baseQuery
            q[kSecReturnData as String] = true
            q[kSecMatchLimit as String] = kSecMatchLimitOne
            var out: CFTypeRef?
            data = SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess ? out as? Data : nil
        }
        return data.flatMap { try? JSONDecoder().decode(Preferences.self, from: $0) } ?? Preferences()
    }

    public func save(_ prefs: Preferences) throws {
        let data = try JSONEncoder().encode(prefs)
        if let file {
            let dir = file.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true,
                                                    attributes: [.posixPermissions: 0o700])
            try data.write(to: file, options: .atomic)
            return
        }
        let update = SecItemUpdate(baseQuery as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if update == errSecSuccess { return }
        guard update == errSecItemNotFound else { throw CredentialStore.KeychainError(status: update) }
        var add = baseQuery
        add[kSecValueData as String] = data
        let status = SecItemAdd(add as CFDictionary, nil)
        guard status == errSecSuccess else { throw CredentialStore.KeychainError(status: status) }
    }
}
