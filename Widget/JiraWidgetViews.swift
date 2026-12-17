import SwiftUI
import WidgetKit
import JiraKit

private let utc = TimeZone(identifier: "UTC")!

struct JiraWidgetView: View {
    let entry: JiraEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch entry.content {
        case .error(let m): message(m, system: "exclamationmark.triangle.fill")
        case .empty: message("No issues", system: "checkmark.circle.fill")
        case .issues(let issues, let total): list(issues, total: total)
        }
    }

    private func message(_ text: String, system: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: system).font(.title2).foregroundStyle(Jira.blue)
            Text(text).font(.callout).foregroundStyle(Jira.subtle).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func list(_ issues: [JiraIssue], total: Int) -> some View {
        let rows = family == .systemSmall ? 1 : family == .systemMedium ? 4 : 8
        VStack(alignment: .leading, spacing: family == .systemMedium ? 3 : 5) {
            header(total: total)
            ForEach(issues.prefix(rows), id: \.key) { row($0) }
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private func header(total: Int) -> some View {
        let content = HStack(spacing: 6) {
            Text("\(total)")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 7).padding(.vertical, 1)
                .background(Jira.blue, in: Capsule())
            Text(total == 1 ? "issue" : "issues").font(.caption.weight(.semibold)).foregroundStyle(Jira.text)
            Spacer()
        }
        if let site = entry.site {
            Link(destination: filterURL(site: site, jql: entry.jql)) { content }
        } else { content }
    }

    private func lozenge(_ i: JiraIssue) -> some View {
        let c = Jira.lozenge(i.statusCategory)
        return Text(i.status.uppercased())
            .font(.system(size: 8.5, weight: .bold))
            .lineLimit(1)
            .foregroundStyle(c.fg)
            .padding(.horizontal, 4).padding(.vertical, 1.5)
            .background(c.bg, in: RoundedRectangle(cornerRadius: 3))
    }

    private func due(_ d: JiraIssue) -> some View {
        Group {
            if let date = d.dueDate {
                Text(date, format: Date.FormatStyle(timeZone: utc).month(.abbreviated).day())
                    .foregroundStyle(isOverdue(date, now: entry.date) ? Jira.overdue : Jira.subtle)
            }
        }
        .font(.system(size: 9.5, weight: .medium))
    }

    @ViewBuilder
    private func keyLine(_ i: JiraIssue) -> some View {
        HStack(spacing: 5) {
            if let p = Jira.priority(i.priority) {
                Image(systemName: p.symbol).font(.system(size: 8, weight: .heavy)).foregroundStyle(p.color)
            }
            Text(i.key).font(.system(size: 11, weight: .semibold)).foregroundStyle(Jira.blue)
        }
    }

    @ViewBuilder
    private func row(_ i: JiraIssue) -> some View {
        let compact = family == .systemMedium
        let content = Group {
            if compact {
                HStack(spacing: 6) {
                    keyLine(i)
                    Text(i.summary).font(.system(size: 11)).foregroundStyle(Jira.text).lineLimit(1)
                    Spacer(minLength: 0)
                    due(i)
                    lozenge(i)
                }
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        keyLine(i)
                        Spacer(minLength: 0)
                        due(i)
                        if let a = i.assigneeInitials {
                            Text(a).font(.system(size: 8, weight: .bold)).foregroundStyle(.white)
                                .frame(width: 16, height: 16).background(Jira.blue, in: Circle())
                        }
                        lozenge(i)
                    }
                    Text(i.summary).font(.system(size: 11)).foregroundStyle(Jira.text)
                        .lineLimit(family == .systemSmall ? 3 : 1)
                }
                .padding(.horizontal, 7).padding(.vertical, 4)
                .background(Jira.card, in: RoundedRectangle(cornerRadius: 6))
            }
        }
        if let site = entry.site {
            Link(destination: browseURL(site: site, key: i.key)) { content }
        } else { content }
    }
}
