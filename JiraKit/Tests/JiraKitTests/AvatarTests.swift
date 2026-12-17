import XCTest
@testable import JiraKit

private final class RecordingTransport: HTTPTransport, @unchecked Sendable {
    var requests: [URLRequest] = []
    var failHosts: Set<String> = []
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        requests.append(request)
        if failHosts.contains(request.url!.host!) { throw URLError(.notConnectedToInternet) }
        return (Data("png:\(request.url!.absoluteString)".utf8),
                HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
    }
}

final class AvatarTests: XCTestCase {
    let creds = Credentials(site: URL(string: "https://acme.atlassian.net")!, email: "a@b.com", apiToken: "tok")

    private func issue(_ key: String, avatar: String?) -> JiraIssue {
        JiraIssue(key: key, summary: "s", status: "To Do", priority: nil, assigneeInitials: "AL", dueDate: nil,
                  assigneeAvatarURL: avatar.flatMap(URL.init(string:)))
    }

    func testParsesAvatarURL() throws {
        let json = #"{"issues":[{"key":"A-1","fields":{"summary":"s","status":{"name":"x"},"assignee":{"displayName":"Ada Lovelace","avatarUrls":{"48x48":"https://avatars.example.com/a.png","24x24":"https://avatars.example.com/a24.png"}}}}]}"#
        XCTAssertEqual(try parseSearchResponse(Data(json.utf8)).issues[0].assigneeAvatarURL?.absoluteString,
                       "https://avatars.example.com/a.png")
    }

    func testNoAvatarURLWhenMissing() throws {
        let json = #"{"issues":[{"key":"A-1","fields":{"summary":"s","status":{"name":"x"},"assignee":{"displayName":"Ada Lovelace"}}}]}"#
        XCTAssertNil(try parseSearchResponse(Data(json.utf8)).issues[0].assigneeAvatarURL)
    }

    func testFetchesByIssueKeySkippingIssuesWithoutAvatar() async {
        let t = RecordingTransport()
        let out = await fetchAvatars(for: [issue("A-1", avatar: "https://avatars.example.com/a.png"), issue("A-2", avatar: nil)],
                                     credentials: creds, transport: t)
        XCTAssertEqual(Array(out.keys), ["A-1"])
        XCTAssertEqual(t.requests.count, 1)
    }

    func testLoginIsNeverSentToOtherHosts() async {
        let t = RecordingTransport()
        _ = await fetchAvatars(for: [issue("A-1", avatar: "https://avatars.example.com/a.png"),
                                     issue("A-2", avatar: "https://acme.atlassian.net/secure/useravatar?id=1")],
                               credentials: creds, transport: t)
        let other = t.requests.first { $0.url!.host == "avatars.example.com" }!
        let own = t.requests.first { $0.url!.host == "acme.atlassian.net" }!
        XCTAssertNil(other.value(forHTTPHeaderField: "Authorization"))
        XCTAssertNotNil(own.value(forHTTPHeaderField: "Authorization"))
    }

    func testOnlyHTTPSIsFetchedAndFailuresAreSkipped() async {
        let t = RecordingTransport()
        t.failHosts = ["bad.example.com"]
        let out = await fetchAvatars(for: [issue("A-1", avatar: "http://avatars.example.com/a.png"),
                                           issue("A-2", avatar: "https://bad.example.com/b.png"),
                                           issue("A-3", avatar: "https://ok.example.com/c.png")],
                                     credentials: creds, transport: t)
        XCTAssertEqual(Array(out.keys), ["A-3"])
    }

    func testSameAvatarURLIsDownloadedOnce() async {
        let t = RecordingTransport()
        let same = "https://avatars.example.com/a.png"
        let out = await fetchAvatars(for: [issue("A-1", avatar: same), issue("A-2", avatar: same)],
                                     credentials: creds, transport: t)
        XCTAssertEqual(t.requests.count, 1)
        XCTAssertEqual(Set(out.keys), ["A-1", "A-2"])
    }
}
