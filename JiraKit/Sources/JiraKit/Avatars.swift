import Foundation

/// Downloads assignee avatar images, keyed by issue key. Widgets can't load remote images
/// themselves, so the timeline provider embeds the bytes.
/// The Jira login is only sent to the user's own Jira host, never to an outside avatar host.
public func fetchAvatars(for issues: [JiraIssue], credentials: Credentials,
                         transport: HTTPTransport = URLSessionTransport()) async -> [String: Data] {
    var byURL: [URL: Data?] = [:]
    var out: [String: Data] = [:]
    for issue in issues {
        guard let url = issue.assigneeAvatarURL, url.scheme == "https" else { continue }
        if byURL[url] == nil {
            var req = URLRequest(url: url)
            if url.host == credentials.site.host {
                let auth = Data("\(credentials.email):\(credentials.apiToken)".utf8).base64EncodedString()
                req.setValue("Basic \(auth)", forHTTPHeaderField: "Authorization")
            }
            if let (data, resp) = try? await transport.send(req), (200..<300).contains(resp.statusCode),
               data.count < 300_000 {
                byURL[url] = .some(data)
            } else {
                byURL[url] = .some(nil)
            }
        }
        if let data = byURL[url] ?? nil { out[issue.key] = data }
    }
    return out
}
