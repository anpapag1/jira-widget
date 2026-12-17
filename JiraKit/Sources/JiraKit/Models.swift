import Foundation

public struct JiraIssue: Equatable, Sendable {
    public let key: String
    public let summary: String
    public let status: String
    public let statusCategory: String
    public let priority: String?
    public let assigneeInitials: String?
    public let dueDate: Date?
    public let assigneeAvatarURL: URL?

    public init(key: String, summary: String, status: String, statusCategory: String = "new", priority: String?,
                assigneeInitials: String?, dueDate: Date?, assigneeAvatarURL: URL? = nil) {
        self.key = key; self.summary = summary; self.status = status; self.statusCategory = statusCategory
        self.priority = priority; self.assigneeInitials = assigneeInitials; self.dueDate = dueDate
        self.assigneeAvatarURL = assigneeAvatarURL
    }
}

public struct SearchResult: Equatable, Sendable {
    public let issues: [JiraIssue]
    public let total: Int?

    public init(issues: [JiraIssue], total: Int?) {
        self.issues = issues; self.total = total
    }
}

private struct SearchDTO: Decodable {
    struct Issue: Decodable {
        struct Fields: Decodable {
            struct Named: Decodable { let name: String?; let statusCategory: Category? }
            struct Category: Decodable { let key: String? }
            struct Person: Decodable { let displayName: String?; let avatarUrls: [String: String]? }
            let summary: String?
            let status: Named?
            let priority: Named?
            let assignee: Person?
            let duedate: String?
        }
        let key: String
        let fields: Fields
    }
    let issues: [Issue]
    let total: Int?
}

private func initials(_ name: String) -> String? {
    let letters = name.split(separator: " ").prefix(2).compactMap { $0.first }.map { String($0).uppercased() }
    return letters.isEmpty ? nil : letters.joined()
}

private func parseDueDate(_ s: String) -> Date? {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "UTC")!
    let parts = s.split(separator: "-").compactMap { Int($0) }
    guard parts.count == 3 else { return nil }
    return cal.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
}

public func parseSearchResponse(_ data: Data) throws -> SearchResult {
    let dto = try JSONDecoder().decode(SearchDTO.self, from: data)
    let issues = dto.issues.map { i in
        JiraIssue(key: i.key,
                  summary: i.fields.summary ?? "",
                  status: i.fields.status?.name ?? "",
                  statusCategory: i.fields.status?.statusCategory?.key ?? "new",
                  priority: i.fields.priority?.name,
                  assigneeInitials: i.fields.assignee?.displayName.flatMap(initials),
                  dueDate: i.fields.duedate.flatMap(parseDueDate),
                  assigneeAvatarURL: i.fields.assignee?.avatarUrls?["48x48"].flatMap(URL.init(string:)))
    }
    return SearchResult(issues: issues, total: dto.total)
}
