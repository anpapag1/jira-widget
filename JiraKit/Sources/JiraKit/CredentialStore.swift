import Foundation
import Security

public struct CredentialStore: Sendable {
    public struct KeychainError: Error { public let status: OSStatus }

    let service: String
    let accessGroup: String?
    let file: URL?

    public init(service: String = "com.local.jirawidget.k7q2x9", accessGroup: String? = nil) {
        self.service = service; self.accessGroup = accessGroup; self.file = nil
    }

    /// File-backed store for the sideloaded build (no Keychain sharing without an Apple signature).
    /// The file lives in a private (0700) folder with 0600 permissions.
    public init(file: URL) {
        self.service = ""; self.accessGroup = nil; self.file = file
    }

    /// Where the sideload build keeps the login: the user's real home, not a sandbox container.
    /// Returns nil unless the bundle's `CredentialBackend` is "file".
    public static func fileURL(forBackend backend: String?) -> URL? {
        guard backend == "file" else { return nil }
        let home = getpwuid(getuid()).map { String(cString: $0.pointee.pw_dir) } ?? NSHomeDirectory()
        return URL(fileURLWithPath: home)
            .appendingPathComponent("Library/Application Support/JiraWidget/credentials.json")
    }

    /// Picks the backend named in the bundle's Info.plist.
    public static func forBundle(_ bundle: Bundle = .main) -> CredentialStore {
        if let f = fileURL(forBackend: bundle.object(forInfoDictionaryKey: "CredentialBackend") as? String) {
            return CredentialStore(file: f)
        }
        return CredentialStore(accessGroup: bundle.object(forInfoDictionaryKey: "KeychainGroup") as? String)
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
        if let file {
            let dir = file.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true,
                                                    attributes: [.posixPermissions: 0o700])
            try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: dir.path)
            try data.write(to: file, options: .atomic)
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
            return
        }
        let update = SecItemUpdate(baseQuery as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if update == errSecSuccess { return }
        guard update == errSecItemNotFound else { throw KeychainError(status: update) }
        var add = baseQuery
        add[kSecValueData as String] = data
        let status = SecItemAdd(add as CFDictionary, nil)
        guard status == errSecSuccess else { throw KeychainError(status: status) }
    }

    public func load() -> Credentials? {
        if let file { return (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(Credentials.self, from: $0) } }
        var q = baseQuery
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var out: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
        return try? JSONDecoder().decode(Credentials.self, from: d)
    }

    public func clear() {
        if let file { try? FileManager.default.removeItem(at: file); return }
        SecItemDelete(baseQuery as CFDictionary)
    }
}
