import Foundation

public enum IssueSort: String, Sendable, CaseIterable {
    case jira, dueDate, priority, status
}

/// A row in a widget list: a group header or an issue.
public enum ListItem: Equatable, Sendable {
    case header(String)
    case issue(JiraIssue)

    public var issue: JiraIssue? { if case .issue(let i) = self { i } else { nil } }
    public var header: String? { if case .header(let h) = self { h } else { nil } }
}

private func priorityRank(_ p: String?) -> Int {
    switch p?.lowercased() {
    case "highest", "blocker", "critical": 0
    case "high", "major": 1
    case "medium": 2
    case "low", "minor": 3
    case "lowest", "trivial": 4
    default: 5
    }
}

private func categoryRank(_ c: String) -> Int {
    switch c { case "indeterminate": 0; case "new": 1; case "done": 2; default: 3 }
}

/// Stable sort: ties keep Jira's order.
public func sortIssues(_ issues: [JiraIssue], by order: IssueSort) -> [JiraIssue] {
    func key(_ i: JiraIssue) -> (Int, Double) {
        switch order {
        case .jira: (0, 0)
        case .dueDate: (i.dueDate == nil ? 1 : 0, i.dueDate?.timeIntervalSince1970 ?? 0)
        case .priority: (priorityRank(i.priority), 0)
        case .status: (categoryRank(i.statusCategory), 0)
        }
    }
    return issues.enumerated()
        .sorted { a, b in
            let (ka, kb) = (key(a.element), key(b.element))
            if ka != kb { return ka < kb }
            return a.offset < b.offset
        }
        .map(\.element)
}

/// Flattens issues into list rows. With grouping, issues are ordered by status (In Progress,
/// To Do, Done) and a header row precedes each status.
public func buildItems(_ issues: [JiraIssue], groupByStatus: Bool) -> [ListItem] {
    guard groupByStatus else { return issues.map { .issue($0) } }
    let ordered = issues.enumerated().sorted { a, b in
        let (ra, rb) = (categoryRank(a.element.statusCategory), categoryRank(b.element.statusCategory))
        if ra != rb { return ra < rb }
        if a.element.status != b.element.status { return a.element.status < b.element.status }
        return a.offset < b.offset
    }.map(\.element)
    var items: [ListItem] = []
    var last: String?
    for i in ordered {
        if i.status != last { items.append(.header(i.status.uppercased())); last = i.status }
        items.append(.issue(i))
    }
    return items
}
