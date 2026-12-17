import Foundation

public struct Credentials: Equatable, Sendable, Codable {
    public let site: URL
    public let email: String
    public let apiToken: String

    public init(site: URL, email: String, apiToken: String) {
        self.site = site; self.email = email; self.apiToken = apiToken
    }
}

public protocol HTTPTransport: Sendable {
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

public struct URLSessionTransport: HTTPTransport {
    public init() {}
    public func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        var r = request
        r.timeoutInterval = 15
        let (data, resp) = try await URLSession.shared.data(for: r)
        guard let http = resp as? HTTPURLResponse else { throw JiraError.decoding }
        return (data, http)
    }
}

public struct JiraClient: Sendable {
    let credentials: Credentials
    let transport: HTTPTransport

    public init(credentials: Credentials, transport: HTTPTransport = URLSessionTransport()) {
        self.credentials = credentials; self.transport = transport
    }

    public func approximateCount(jql: String) async throws -> Int {
        let data = try await post("rest/api/3/search/approximate-count", body: ["jql": jql])
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let n = obj["count"] as? Int else { throw JiraError.decoding }
        return n
    }

    public func search(jql: String, maxResults: Int) async throws -> SearchResult {
        let body: [String: Any] = [
            "jql": jql, "maxResults": maxResults,
            "fields": ["summary", "status", "priority", "assignee", "duedate"],
        ]
        let data = try await post("rest/api/3/search/jql", body: body)
        do { return try parseSearchResponse(data) } catch { throw JiraError.decoding }
    }

    private func post(_ path: String, body: [String: Any]) async throws -> Data {
        var req = URLRequest(url: credentials.site.appendingPathComponent(path))
        req.httpMethod = "POST"
        let auth = Data("\(credentials.email):\(credentials.apiToken)".utf8).base64EncodedString()
        req.setValue("Basic \(auth)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let data: Data, http: HTTPURLResponse
        do { (data, http) = try await transport.send(req) }
        catch is URLError { throw JiraError.offline }

        switch http.statusCode {
        case 200..<300: return data
        case 401, 403: throw JiraError.unauthorized
        case 400:
            let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            let msg = (obj?["errorMessages"] as? [String])?.first ?? "Jira could not run this JQL"
            throw JiraError.badQuery(msg)
        default: throw JiraError.server(http.statusCode)
        }
    }
}
