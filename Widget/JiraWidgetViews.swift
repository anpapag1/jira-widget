import SwiftUI
import WidgetKit
import JiraKit

struct JiraWidgetView: View {
    let entry: JiraEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch entry.content {
        case .error(let m): message(m, system: "exclamationmark.triangle")
        case .empty: message("No issues", system: "checkmark.circle")
        case .issues(let issues, let total): list(issues, total: total)
        }
    }

    private func message(_ text: String, system: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: system).font(.title2)
            Text(text).font(.callout).multilineTextAlignment(.center)
        }
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func list(_ issues: [JiraIssue], total: Int) -> some View {
        let rows = family == .systemSmall ? 1 : family == .systemMedium ? 4 : 8
        VStack(alignment: .leading, spacing: 6) {
            header(total: total)
            ForEach(issues.prefix(rows), id: \.key) { row($0) }
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private func header(total: Int) -> some View {
        let content = HStack {
            Text("\(total)").font(.title2.bold())
            Text(total == 1 ? "issue" : "issues").font(.caption).foregroundStyle(.secondary)
            Spacer()
        }
        if let site = entry.site {
            Link(destination: filterURL(site: site, jql: entry.jql)) { content }
        } else { content }
    }

    @ViewBuilder
    private func row(_ i: JiraIssue) -> some View {
        let content = VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 6) {
                Text(i.key).font(.caption.bold())
                Text(i.status).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                Spacer(minLength: 0)
                if let d = i.dueDate {
                    Text(d, format: .dateTime.month(.abbreviated).day())
                        .font(.caption2)
                        .foregroundStyle(d < .now ? Color.red : Color.secondary)
                }
                if let a = i.assigneeInitials { Text(a).font(.caption2).foregroundStyle(.secondary) }
            }
            Text(i.summary).font(.caption).lineLimit(family == .systemSmall ? 3 : 1)
        }
        if let site = entry.site {
            Link(destination: browseURL(site: site, key: i.key)) { content }
        } else { content }
    }
}
