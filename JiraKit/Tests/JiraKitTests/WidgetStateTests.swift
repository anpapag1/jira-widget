import XCTest
@testable import JiraKit

private struct FixedTransport: HTTPTransport {
    let data: Data; let code: Int
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        (data, HTTPURLResponse(url: request.url!, statusCode: code, httpVersion: nil, headerFields: nil)!)
    }
}

final class WidgetStateTests: XCTestCase {
    var store: CredentialStore!
    let site = URL(string: "https://acme.atlassian.net")!

    override func setUp() { store = CredentialStore(service: "test.jirawidget.\(UUID().uuidString)") }
    override func tearDown() { store.clear() }

    private func load(_ data: String, _ code: Int = 200) async -> WidgetContent {
        await loadContent(jql: "x", rowLimit: 4, store: store) { c in
            JiraClient(credentials: c, transport: FixedTransport(data: Data(data.utf8), code: code))
        }
    }
    private func saveCreds() throws {
        try store.save(Credentials(site: site, email: "a@b.com", apiToken: "t"))
    }

    func testNoCredentials() async {
        let c = await load("{}")
        XCTAssertEqual(c, .error("Add your Jira login in the JiraWidget app"))
    }

    func testZeroResults() async throws {
        try saveCreds()
        let c = await load(#"{"issues":[],"total":0}"#)
        XCTAssertEqual(c, .empty)
    }

    func testMapsError() async throws {
        try saveCreds()
        let c = await load("", 401)
        XCTAssertEqual(c, .error(JiraError.unauthorized.userMessage))
    }

    func testReturnsIssuesAndTotal() async throws {
        try saveCreds()
        let json = #"{"issues":[{"key":"A-1","fields":{"summary":"s","status":{"name":"To Do"}}}],"total":9}"#
        let c = await load(json)
        guard case .issues(let list, let total) = c else { return XCTFail("\(c)") }
        XCTAssertEqual(list.map(\.key), ["A-1"])
        XCTAssertEqual(total, 9)
    }

    func testBrowseURL() {
        XCTAssertEqual(browseURL(site: site, key: "ABC-1").absoluteString, "https://acme.atlassian.net/browse/ABC-1")
    }

    func testFilterURLEncodesSpecials() throws {
        let jql = #"summary ~ "a & b" AND text ~ "Ελλάδα""#
        let url = filterURL(site: site, jql: jql)
        let comps = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
        XCTAssertEqual(comps.path, "/issues/")
        XCTAssertEqual(comps.queryItems?.first(where: { $0.name == "jql" })?.value, jql)
        XCTAssertFalse(url.absoluteString.contains(" & "))
    }
}
