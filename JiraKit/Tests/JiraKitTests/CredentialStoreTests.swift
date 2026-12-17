import XCTest
@testable import JiraKit

final class CredentialStoreTests: XCTestCase {
    var store: CredentialStore!

    override func setUp() {
        store = CredentialStore(service: "test.jirawidget.\(UUID().uuidString)")
    }
    override func tearDown() { store.clear() }

    private func creds(_ token: String) -> Credentials {
        Credentials(site: URL(string: "https://acme.atlassian.net")!, email: "a@b.com", apiToken: token)
    }

    func testSaveLoadClearRoundTrip() throws {
        XCTAssertNil(store.load())
        try store.save(creds("one"))
        XCTAssertEqual(store.load(), creds("one"))
        store.clear()
        XCTAssertNil(store.load())
    }

    func testSaveOverwrites() throws {
        try store.save(creds("one"))
        try store.save(creds("two"))
        XCTAssertEqual(store.load(), creds("two"))
    }
}
