import SwiftUI
import WidgetKit
import JiraKit

private let utc = TimeZone(identifier: "UTC")!

struct JiraWidgetView: View {
    let entry: JiraEntry
    @Environment(\.widgetFamily) private var family

    private var big: Bool { family == .systemLarge }
    private var showSummary: Bool {
        switch entry.layout {
        case .summary: true
        case .list: false
        case .automatic: family == .systemSmall
        }
    }

    var body: some View {
        Group { content }
            .widgetURL(entry.site.map { filterURL(site: $0, jql: entry.jql) })
    }

    @ViewBuilder
    private var content: some View {
        switch entry.content {
        case .error(let m): message(m, system: "exclamationmark.triangle.fill")
        case .empty:
            if showSummary { summary(total: 0, top: nil) } else { message("No issues", system: "checkmark.circle.fill") }
        case .issues(let issues, let total):
            if showSummary { summary(total: total, top: issues.first) } else { list(issues, total: total) }
        }
    }

    private func message(_ text: String, system: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: system).font(.title2).foregroundStyle(Jira.blue)
            Text(text).font(.callout).foregroundStyle(Jira.subtle).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: summary card (count + sparkline)

    @ViewBuilder
    private func summary(total: Int, top: JiraIssue?) -> some View {
        let label = entry.jql == defaultJQL ? "My Issues" : "Issues"
        let wide = family != .systemSmall
        let content = HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                JiraMark().frame(width: 30, height: 30)
                Spacer(minLength: 0)
                Text("\(total)").font(.system(size: wide ? 56 : 48, weight: .regular)).foregroundStyle(Jira.text)
                    .minimumScaleFactor(0.6).lineLimit(1)
                Text(label).font(.system(size: wide ? 19 : 15, weight: .regular)).foregroundStyle(Jira.text)
            }
            if wide {
                Sparkline(values: entry.history.count > 1 ? entry.history : [total, total])
                    .frame(maxWidth: .infinity, maxHeight: big ? 120 : 70)
                    .padding(.bottom, 6)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        if let site = entry.site {
            Link(destination: filterURL(site: site, jql: entry.jql)) { content.contentShape(Rectangle()) }
        } else { content }
    }

    // MARK: list card

    @ViewBuilder
    private func list(_ issues: [JiraIssue], total: Int) -> some View {
        let shown = Array(issues.prefix(rowLimit(for: family)))
        VStack(alignment: .leading, spacing: 0) {
            header
            ForEach(Array(shown.enumerated()), id: \.element.key) { idx, issue in
                if idx > 0 { Jira.divider.frame(height: 1) }
                row(issue)
            }
            Spacer(minLength: 0)
            if big { footer }
        }
    }

    @ViewBuilder
    private var header: some View {
        let content = HStack(spacing: 8) {
            JiraMark().frame(width: big ? 30 : 24, height: big ? 30 : 24)
            Text("Jira").font(.system(size: big ? 24 : 19, weight: .semibold)).foregroundStyle(Jira.text)
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Jira.subtle)
        }
        .padding(.bottom, big ? 8 : 4)
        if let site = entry.site {
            Link(destination: filterURL(site: site, jql: entry.jql)) { content.contentShape(Rectangle()) }
        } else { content }
    }

    @ViewBuilder
    private var footer: some View {
        let content = Text("Open Jira").font(.system(size: 15, weight: .semibold)).foregroundStyle(Jira.blue)
            .frame(maxWidth: .infinity).padding(.top, 6)
        if let site = entry.site { Link(destination: site) { content.contentShape(Rectangle()) } } else { content }
    }

    private func pill(_ i: JiraIssue) -> some View {
        let c = Jira.status(i.statusCategory)
        return Text(i.status)
            .font(.system(size: big ? 12 : 10, weight: .semibold))
            .lineLimit(1)
            .foregroundStyle(c.pillFG)
            .padding(.horizontal, big ? 11 : 8).padding(.vertical, big ? 4 : 3)
            .background(c.pillBG, in: Capsule())
    }

    @ViewBuilder
    private func row(_ i: JiraIssue) -> some View {
        let c = Jira.status(i.statusCategory)
        let content = HStack(spacing: big ? 12 : 9) {
            RoundedRectangle(cornerRadius: 3).fill(c.dot).frame(width: big ? 13 : 11, height: big ? 13 : 11)
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    Text(i.key).font(.system(size: big ? 15 : 12, weight: .bold)).foregroundStyle(Jira.text)
                    if let p = Jira.priority(i.priority) {
                        Image(systemName: p.symbol).font(.system(size: 8, weight: .heavy)).foregroundStyle(p.color)
                    }
                    if let d = i.dueDate {
                        Text(d, format: Date.FormatStyle(timeZone: utc).month(.abbreviated).day())
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(isOverdue(d, now: entry.date) ? Jira.overdue : Jira.subtle)
                    }
                }
                Text(i.summary).font(.system(size: big ? 12 : 10.5)).foregroundStyle(Jira.text.opacity(0.85)).lineLimit(1)
            }
            Spacer(minLength: 4)
            pill(i)
        }
        .padding(.vertical, big ? 9 : 4)
        if let site = entry.site {
            Link(destination: browseURL(site: site, key: i.key)) { content.contentShape(Rectangle()) }
        } else { content }
    }
}
