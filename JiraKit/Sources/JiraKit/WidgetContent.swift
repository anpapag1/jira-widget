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
        let client = clientFactory(creds)
        let q = effectiveJQL(jql)
        let r = try await client.search(jql: q, maxResults: rowLimit)
        if r.issues.isEmpty { return .empty }
        var total = r.total ?? r.issues.count
        if r.total == nil, r.issues.count >= rowLimit, let n = try? await client.approximateCount(jql: q) {
            total = max(n, r.issues.count)
        }
        return .issues(r.issues, total: total)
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

public func effectiveJQL(_ raw: String) -> String {
    let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    return t.isEmpty ? defaultJQL : t
}

/// Due dates are UTC-midnight "day" values; overdue means the due day is before today's local day.
public func isOverdue(_ due: Date, now: Date, calendar: Calendar = .current) -> Bool {
    var utc = Calendar(identifier: .gregorian); utc.timeZone = TimeZone(identifier: "UTC")!
    let d = utc.dateComponents([.year, .month, .day], from: due)
    let t = calendar.dateComponents([.year, .month, .day], from: now)
    return (d.year!, d.month!, d.day!) < (t.year!, t.month!, t.day!)
}

/// The title a widget shows: the user's custom name (trimmed, at most 40 characters) or the fallback.
public func displayName(_ raw: String, fallback: String) -> String {
    let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    return t.isEmpty ? fallback : String(t.prefix(40))
}
