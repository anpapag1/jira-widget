import XCTest
@testable import JiraKit

private final class StubTransport: HTTPTransport, @unchecked Sendable {
    var lastRequest: URLRequest?
    var result: Result<(Data, Int), Error>
    init(_ result: Result<(Data, Int), Error>) { self.result = result }
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        lastRequest = request
        let (data, code) = try result.get()
        return (data, HTTPURLResponse(url: request.url!, statusCode: code, httpVersion: nil, headerFields: nil)!)
    }
}

final class JiraClientTests: XCTestCase {
    let creds = Credentials(site: URL(string: "https://acme.atlassian.net")!, email: "a@b.com", apiToken: "tok")
    let ok = Data(#"{"issues":[]}"#.utf8)

    func testRequestShape() async throws {
        let t = StubTransport(.success((ok, 200)))
        let jql = #"summary ~ "a & b" AND text ~ "Ελλάδα""#
        _ = try await JiraClient(credentials: creds, transport: t).search(jql: jql, maxResults: 4)
        let req = try XCTUnwrap(t.lastRequest)
        XCTAssertEqual(req.httpMethod, "POST")
        XCTAssertEqual(req.url?.absoluteString, "https://acme.atlassian.net/rest/api/3/search/jql")
        XCTAssertEqual(req.value(forHTTPHeaderField: "Authorization"),
                       "Basic " + Data("a@b.com:tok".utf8).base64EncodedString())
        let body = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(req.httpBody)) as? [String: Any])
        XCTAssertEqual(body["jql"] as? String, jql)
        XCTAssertEqual(body["maxResults"] as? Int, 4)
        XCTAssertEqual(body["fields"] as? [String], ["summary", "status", "priority", "assignee", "duedate"])
    }

    func test401() async {
        let c = JiraClient(credentials: creds, transport: StubTransport(.success((Data(), 401))))
        do { _ = try await c.search(jql: "x", maxResults: 1); XCTFail() }
        catch { XCTAssertEqual(error as? JiraError, .unauthorized) }
    }

    func test400SurfacesJiraMessage() async {
        let body = Data(#"{"errorMessages":["Error in the JQL Query: bad"]}"#.utf8)
        let c = JiraClient(credentials: creds, transport: StubTransport(.success((body, 400))))
        do { _ = try await c.search(jql: "x", maxResults: 1); XCTFail() }
        catch { XCTAssertEqual(error as? JiraError, .badQuery("Error in the JQL Query: bad")) }
    }

    func testURLErrorMapsToOffline() async {
        for code in [URLError.Code.notConnectedToInternet, .timedOut] {
            let c = JiraClient(credentials: creds, transport: StubTransport(.failure(URLError(code))))
            do { _ = try await c.search(jql: "x", maxResults: 1); XCTFail() }
            catch { XCTAssertEqual(error as? JiraError, .offline) }
        }
    }

    func test500() async {
        let c = JiraClient(credentials: creds, transport: StubTransport(.success((Data(), 500))))
        do { _ = try await c.search(jql: "x", maxResults: 1); XCTFail() }
        catch { XCTAssertEqual(error as? JiraError, .server(500)) }
    }
}
