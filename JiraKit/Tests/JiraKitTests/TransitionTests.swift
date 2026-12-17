import XCTest
@testable import JiraKit

private final class SeqTransport: HTTPTransport, @unchecked Sendable {
    var requests: [URLRequest] = []
    var responses: [(Data, Int)]
    init(_ r: [(Data, Int)]) { responses = r }
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        requests.append(request)
        let (d, c) = responses.removeFirst()
        return (d, HTTPURLResponse(url: request.url!, statusCode: c, httpVersion: nil, headerFields: nil)!)
    }
}

final class TransitionTests: XCTestCase {
    let creds = Credentials(site: URL(string: "https://acme.atlassian.net")!, email: "a@b.com", apiToken: "tok")
    let transitions = Data(#"""
    {"transitions":[
      {"id":"11","name":"Start","to":{"name":"In Progress","statusCategory":{"key":"indeterminate"}}},
      {"id":"21","name":"Finish","to":{"name":"Done","statusCategory":{"key":"done"}}},
      {"id":"31","name":"Back","to":{"name":"To Do","statusCategory":{"key":"new"}}}]}
    """#.utf8)

    func testNextCategory() {
        XCTAssertEqual(nextCategory(after: "new"), "indeterminate")
        XCTAssertEqual(nextCategory(after: "indeterminate"), "done")
        XCTAssertNil(nextCategory(after: "done"))
    }

    func testPicksTransitionIntoNextCategory() throws {
        let list = try parseTransitions(transitions)
        XCTAssertEqual(pickTransition(list, from: "new")?.id, "11")
        XCTAssertEqual(pickTransition(list, from: "indeterminate")?.id, "21")
        XCTAssertNil(pickTransition(list, from: "done"))
    }

    func testAdvanceFetchesThenPostsChosenTransition() async throws {
        let t = SeqTransport([(transitions, 200), (Data(), 204)])
        let name = try await JiraClient(credentials: creds, transport: t).advance(issueKey: "ABC-12", from: "new")
        XCTAssertEqual(name, "In Progress")
        XCTAssertEqual(t.requests[0].httpMethod, "GET")
        XCTAssertEqual(t.requests[0].url?.absoluteString, "https://acme.atlassian.net/rest/api/3/issue/ABC-12/transitions")
        XCTAssertEqual(t.requests[1].httpMethod, "POST")
        let body = try JSONSerialization.jsonObject(with: XCTUnwrap(t.requests[1].httpBody)) as? [String: Any]
        XCTAssertEqual((body?["transition"] as? [String: Any])?["id"] as? String, "11")
    }

    func testAdvanceDoesNothingWhenNoNextStatus() async {
        let t = SeqTransport([(transitions, 200)])
        do { _ = try await JiraClient(credentials: creds, transport: t).advance(issueKey: "ABC-12", from: "done"); XCTFail() }
        catch { XCTAssertEqual(error as? JiraError, .noTransition) }
        XCTAssertEqual(t.requests.count, 0)   // nothing to advance: no request at all
    }

    func testAdvanceReportsMissingTransition() async {
        let t = SeqTransport([(Data(#"{"transitions":[]}"#.utf8), 200)])
        do { _ = try await JiraClient(credentials: creds, transport: t).advance(issueKey: "ABC-12", from: "new"); XCTFail() }
        catch { XCTAssertEqual(error as? JiraError, .noTransition) }
        XCTAssertEqual(t.requests.count, 1)   // no POST
    }

    func testRejectsMalformedIssueKey() async {
        let t = SeqTransport([])
        do { _ = try await JiraClient(credentials: creds, transport: t).advance(issueKey: "../../x?y=1", from: "new"); XCTFail() }
        catch { XCTAssertEqual(error as? JiraError, .noTransition) }
        XCTAssertEqual(t.requests.count, 0)
    }
}
