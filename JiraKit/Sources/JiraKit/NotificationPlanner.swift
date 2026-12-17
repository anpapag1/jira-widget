import Foundation

public struct NotificationState: Codable, Equatable, Sendable {
    public var knownKeys: Set<String>
    public var dueNotified: Set<String>   // "KEY@yyyy-MM-dd", only for the current day
    public init(knownKeys: Set<String>, dueNotified: Set<String>) {
        self.knownKeys = knownKeys; self.dueNotified = dueNotified
    }
}

public struct PlannedNotification: Equatable, Sendable {
    public enum Kind: Sendable { case assigned, dueToday }
    public let kind: Kind
    public let issueKey: String
    public let title: String
    public let body: String
}

/// Decides which notifications to show for the user's assigned, unresolved issues.
/// The first run (state == nil) only records a baseline so existing tickets don't all pop up.
public func planNotifications(current: [JiraIssue], state: NotificationState?, now: Date,
                              calendar: Calendar = .current) -> (notifications: [PlannedNotification], state: NotificationState) {
    let today = dayString(calendar.dateComponents([.year, .month, .day], from: now))
    let keys = Set(current.map(\.key))
    guard let state else {
        return ([], NotificationState(knownKeys: keys, dueNotified: []))
    }
    var utc = Calendar(identifier: .gregorian); utc.timeZone = TimeZone(identifier: "UTC")!
    var out: [PlannedNotification] = []
    var dueNotified = state.dueNotified.filter { $0.hasSuffix("@" + today) }

    for i in current {
        let isNew = !state.knownKeys.contains(i.key)
        let dueToday = i.dueDate.map { dayString(utc.dateComponents([.year, .month, .day], from: $0)) == today } ?? false
        let dueID = "\(i.key)@\(today)"
        if dueToday, !dueNotified.contains(dueID) {
            out.append(PlannedNotification(kind: .dueToday, issueKey: i.key, title: "\(i.key) is due today", body: i.summary))
            dueNotified.insert(dueID)
        } else if isNew {
            out.append(PlannedNotification(kind: .assigned, issueKey: i.key, title: "\(i.key) assigned to you", body: i.summary))
        }
    }
    return (out, NotificationState(knownKeys: keys, dueNotified: dueNotified))
}

private func dayString(_ c: DateComponents) -> String {
    String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
}
