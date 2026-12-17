import Foundation

public enum WidgetContent: Equatable, Sendable {
    case issues([JiraIssue], total: Int)
    case empty
    case error(String)
}

public let defaultJQL = "assignee = currentUser() AND resolution = Unresolved ORDER BY priority DESC, updated DESC"

public func loadContent(jql: String, rowLimit: Int, store: CredentialStore,
                        clientFactory: (Credentials) -> JiraClient) async -> WidgetContent {
    guard let creds = store.load() else { return .error(JiraError.noCredentials.userMessage) }
    do {
        let r = try await clientFactory(creds).search(jql: jql.isEmpty ? defaultJQL : jql, maxResults: rowLimit)
        if r.issues.isEmpty { return .empty }
        return .issues(r.issues, total: r.total ?? r.issues.count)
    } catch let e as JiraError {
        return .error(e.userMessage)
    } catch {
        return .error(JiraError.offline.userMessage)
    }
}

public func browseURL(site: URL, key: String) -> URL {
    site.appendingPathComponent("browse").appendingPathComponent(key)
}

public func filterURL(site: URL, jql: String) -> URL {
    var c = URLComponents(url: site.appendingPathComponent("issues/"), resolvingAgainstBaseURL: false)!
    c.queryItems = [URLQueryItem(name: "jql", value: jql)]
    // URLComponents leaves "&" and "+" literal in query values; encode them explicitly.
    var q = c.percentEncodedQuery ?? ""
    q = q.replacingOccurrences(of: "&", with: "%26", range: q.range(of: "jql=").map { $0.upperBound..<q.endIndex })
    c.percentEncodedQuery = q.replacingOccurrences(of: "+", with: "%2B")
    return c.url!
}
