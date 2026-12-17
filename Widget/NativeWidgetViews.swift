import SwiftUI
import WidgetKit
import JiraKit

private let utc = TimeZone(identifier: "UTC")!

/// Standard macOS widget styling: system fonts, semantic colors, vibrancy and accent tinting.
struct NativeWidgetView: View {
    let entry: JiraEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode

    private var roomy: Bool { family == .systemLarge || family == .systemExtraLarge }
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
        case .error(let m): message(m, system: "exclamationmark.triangle")
        case .empty:
            if showSummary { summary(total: 0, top: nil) } else { message("No issues", system: "checkmark.circle") }
        case .issues(let issues, let total):
            if showSummary { summary(total: total, top: issues.first) } else { list(issues, total: total) }
        }
    }

    private func message(_ text: String, system: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: system).font(.title2).widgetAccentable()
            Text(text).font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: summary

    @ViewBuilder
    private func summary(total: Int, top: JiraIssue?) -> some View {
        let wide = family != .systemSmall
        let content = HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Image(systemName: "checklist").font(.title3).foregroundStyle(.tint).widgetAccentable()
                Spacer(minLength: 0)
                Text("\(total)").font(.system(size: wide ? 54 : 46, weight: .semibold, design: .rounded))
                    .minimumScaleFactor(0.6).lineLimit(1)
                Text(entry.jql == defaultJQL ? "My Issues" : "Issues")
                    .font(.system(size: wide ? 17 : 14, weight: .medium)).foregroundStyle(.secondary)
            }
            if wide {
                Sparkline(values: entry.history.count > 1 ? entry.history : [total, total], color: .accentColor)
                    .widgetAccentable()
                    .frame(maxWidth: .infinity, maxHeight: roomy ? 130 : 70)
                    .padding(.bottom, 6)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        if let site = entry.site {
            Link(destination: filterURL(site: site, jql: entry.jql)) { content.contentShape(Rectangle()) }
        } else { content }
    }

    // MARK: list

    @ViewBuilder
    private func list(_ issues: [JiraIssue], total: Int) -> some View {
        let per = rowLimit(for: family)
        let shown = Array(issues.dropFirst(entry.page * per).prefix(per))
        VStack(alignment: .leading, spacing: 0) {
            header(total: total)
            ForEach(Array(shown.enumerated()), id: \.element.key) { idx, issue in
                if idx > 0 { Divider() }
                row(issue)
            }
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private func header(total: Int) -> some View {
        let brand = HStack(spacing: 6) {
            Image(systemName: "checklist").foregroundStyle(.tint).widgetAccentable()
            Text("Issues").font(.headline)
            Text("\(total)").font(.subheadline).foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
        let open = Image(systemName: "chevron.right").font(.caption.weight(.semibold))
            .foregroundStyle(.tertiary).frame(width: 18, height: 24)
        HStack(spacing: 6) {
            if let site = entry.site {
                Link(destination: filterURL(site: site, jql: entry.jql)) { brand.contentShape(Rectangle()) }
            } else { brand }
            if entry.pages > 1 {
                PageNav(key: entry.pageKey, page: entry.page, pages: entry.pages,
                        tint: .accentColor, fill: Color.primary.opacity(0.1))
                    .widgetAccentable()
            }
            if let site = entry.site {
                Link(destination: filterURL(site: site, jql: entry.jql)) { open.contentShape(Rectangle()) }
            } else { open }
        }
        .padding(.bottom, 4)
    }

    private func statusColor(_ category: String) -> Color {
        switch category { case "done": .green; case "indeterminate": .blue; default: .orange }
    }

    private func priorityColor(_ symbol: String) -> Color {
        symbol.hasPrefix("chevron.up") ? .red : symbol == "equal" ? .orange : .blue
    }

    @ViewBuilder
    private func row(_ i: JiraIssue) -> some View {
        let content = HStack(spacing: 10) {
            Circle().fill(statusColor(i.statusCategory)).frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    Text(i.key).font(.system(size: roomy ? 13 : 12, weight: .semibold))
                    if let p = Jira.priority(i.priority) {
                        Image(systemName: p.symbol).font(.system(size: 8, weight: .heavy))
                            .foregroundStyle(priorityColor(p.symbol))
                    }
                    if let d = i.dueDate {
                        Text(d, format: Date.FormatStyle(timeZone: utc).month(.abbreviated).day())
                            .font(.caption2)
                            .foregroundStyle(isOverdue(d, now: entry.date) ? Color.red : Color.secondary)
                    }
                }
                Text(i.summary).font(.system(size: roomy ? 11 : 10.5)).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 4)
            Text(i.status).font(.caption2.weight(.medium)).lineLimit(1)
                .padding(.horizontal, 7).padding(.vertical, 2)
                .background(renderingMode == .fullColor ? Color.primary.opacity(0.08) : Color.primary.opacity(0.22), in: Capsule())
        }
        .padding(.vertical, roomy ? 5 : 4)
        if let site = entry.site {
            Link(destination: browseURL(site: site, key: i.key)) { content.contentShape(Rectangle()) }
        } else { content }
    }
}
