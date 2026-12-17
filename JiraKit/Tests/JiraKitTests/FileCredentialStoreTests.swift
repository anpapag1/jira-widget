import XCTest
@testable import JiraKit

final class FileCredentialStoreTests: XCTestCase {
    let creds = Credentials(site: URL(string: "https://acme.atlassian.net")!, email: "a@b.com", apiToken: "tok")

    private func tempFile() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString).appendingPathComponent("sub/credentials.json")
    }

    func testRoundTripCreatesFolderAndPrivatePermissions() throws {
        let f = tempFile()
        let store = CredentialStore(file: f)
        XCTAssertNil(store.load())
        try store.save(creds)
        XCTAssertEqual(store.load(), creds)
        let filePerm = try FileManager.default.attributesOfItem(atPath: f.path)[.posixPermissions] as? Int
        let dirPerm = try FileManager.default.attributesOfItem(atPath: f.deletingLastPathComponent().path)[.posixPermissions] as? Int
        XCTAssertEqual(filePerm, 0o600)
        XCTAssertEqual(dirPerm, 0o700)
    }

    func testSaveOverwrites() throws {
        let store = CredentialStore(file: tempFile())
        try store.save(creds)
        let other = Credentials(site: creds.site, email: "x@y.com", apiToken: "new")
        try store.save(other)
        XCTAssertEqual(store.load(), other)
    }

    func testClearRemovesFile() throws {
        let store = CredentialStore(file: tempFile())
        try store.save(creds)
        store.clear()
        XCTAssertNil(store.load())
    }

    func testCorruptFileLoadsAsNil() throws {
        let f = tempFile()
        try FileManager.default.createDirectory(at: f.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: f)
        XCTAssertNil(CredentialStore(file: f).load())
    }

    func testBundleSelectsBackend() {
        XCTAssertNotNil(CredentialStore.fileURL(forBackend: "file"))
        XCTAssertNil(CredentialStore.fileURL(forBackend: "keychain"))
        XCTAssertNil(CredentialStore.fileURL(forBackend: nil))
    }
}
