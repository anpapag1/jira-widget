import XCTest
@testable import JiraKit

private struct RoutingTransport: HTTPTransport {
    let routes: [String: String]
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let body = routes[request.url!.path] ?? "{}"
        return (Data(body.utf8), HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
    }
}

final class ReviewFixTests: XCTestCase {
    let site = URL(string: "https://acme.atlassian.net")!

    func testHeaderCountComesFromApproximateCountWhenTotalMissing() async throws {
        let store = CredentialStore(service: "test.jirawidget.\(UUID().uuidString)")
        defer { store.clear() }
        try store.save(Credentials(site: site, email: "a@b.com", apiToken: "t"))
        let search = #"{"issues":[{"key":"A-1","fields":{"summary":"s","status":{"name":"To Do"}}}],"isLast":false}"#
        let routes = ["/rest/api/3/search/jql": search, "/rest/api/3/search/approximate-count": #"{"count":50}"#]
        let c = await loadContent(jql: "x", rowLimit: 1, store: store) {
            JiraClient(credentials: $0, transport: RoutingTransport(routes: routes))
        }
        guard case .issues(_, let total) = c else { return XCTFail("\(c)") }
        XCTAssertEqual(total, 50)
    }

    func testStatusCategoryParsed() throws {
        let json = #"{"issues":[{"key":"A-1","fields":{"summary":"s","status":{"name":"Review","statusCategory":{"key":"indeterminate"}}}}]}"#
        XCTAssertEqual(try parseSearchResponse(Data(json.utf8)).issues[0].statusCategory, "indeterminate")
    }

    func testOverdueUsesDayNotInstant() {
        var athens = Calendar(identifier: .gregorian); athens.timeZone = TimeZone(identifier: "Europe/Athens")!
        func utcMidnight(_ d: Int) -> Date {
            var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!
            return c.date(from: DateComponents(year: 2026, month: 12, day: d))!
        }
        let now = athens.date(from: DateComponents(year: 2026, month: 12, day: 17, hour: 22))!
        XCTAssertFalse(isOverdue(utcMidnight(17), now: now, calendar: athens))
        XCTAssertTrue(isOverdue(utcMidnight(16), now: now, calendar: athens))
        XCTAssertFalse(isOverdue(utcMidnight(18), now: now, calendar: athens))
    }

    func testEffectiveJQL() {
        XCTAssertEqual(effectiveJQL("  "), defaultJQL)
        XCTAssertEqual(effectiveJQL(""), defaultJQL)
        XCTAssertEqual(effectiveJQL("  project = A "), "project = A")
    }
}

final class DisplayNameTests: XCTestCase {
    func testEmptyAndWhitespaceUseFallback() {
        XCTAssertEqual(displayName("", fallback: "Jira"), "Jira")
        XCTAssertEqual(displayName("   \n ", fallback: "Jira"), "Jira")
    }

    func testTrimsCustomName() {
        XCTAssertEqual(displayName("  My sprint  ", fallback: "Jira"), "My sprint")
    }

    func testCapsLengthAtForty() {
        let long = String(repeating: "Α", count: 60)
        XCTAssertEqual(displayName(long, fallback: "Jira").count, 40)
    }
}
