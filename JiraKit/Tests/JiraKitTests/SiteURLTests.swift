import XCTest
@testable import JiraKit

final class SiteURLTests: XCTestCase {
    func testNormalizeSiteURL() {
        let expected = URL(string: "https://acme.atlassian.net")
        XCTAssertEqual(normalizeSiteURL("acme.atlassian.net"), expected)
        XCTAssertEqual(normalizeSiteURL("https://acme.atlassian.net/"), expected)
        XCTAssertEqual(normalizeSiteURL("  https://acme.atlassian.net  "), expected)
        XCTAssertEqual(normalizeSiteURL("https://acme.atlassian.net/jira/software"), expected)
    }

    func testInvalidSiteURLIsNil() {
        XCTAssertNil(normalizeSiteURL(""))
        XCTAssertNil(normalizeSiteURL("not a url"))
    }
}
