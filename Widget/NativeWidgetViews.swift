import SwiftUI
import WidgetKit
import JiraKit

private let utc = TimeZone(identifier: "UTC")!

/// Standard macOS widget styling: system fonts, semantic colors, vibrancy and accent tinting.
struct NativeWidgetView: View {
    let entry: JiraEntry
    @Environment(\.widgetFamily) private var widgetFamily
    @Environment(\.familyOverride) private var familyOverride
    private var family: WidgetFamily { familyOverride ?? widgetFamily }
    @Environment(\.widgetRenderingMode) private var renderingMode

    private var roomy: Bool { family.isRoomy }
    private var portrait: Bool { family.isExtraLargePortrait }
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
        let content = (portrait ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(alignment: .bottom, spacing: 12))) {
            VStack(alignment: .leading, spacing: 0) {
                Image(systemName: "checklist").font(.title3).foregroundStyle(.tint).widgetAccentable()
                Spacer(minLength: 0)
                Text("\(total)").font(.system(size: wide ? 54 : 46, weight: .semibold, design: .rounded))
                    .minimumScaleFactor(0.6).lineLimit(1)
                Text(displayName(entry.name, fallback: entry.jql == defaultJQL ? "My Issues" : "Issues"))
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
        let shown = Array(buildItems(issues, groupByStatus: entry.groupByStatus).dropFirst(entry.page * per).prefix(per))
        VStack(alignment: .leading, spacing: 0) {
            header(total: total)
            rowsBody(shown)
            Spacer(minLength: 0)
        }
    }


    @ViewBuilder
    private func rowsBody(_ shown: [ListItem]) -> some View {
        if family == .systemExtraLarge {
            let half = (shown.count + 1) / 2
            HStack(alignment: .top, spacing: 20) {
                column(Array(shown.prefix(half)))
                column(Array(shown.dropFirst(half)))
            }
        } else {
            column(shown)
        }
    }


    private func groupHeader(_ title: String) -> some View {
        Text(title).font(.system(size: 10, weight: .bold)).tracking(0.6)
            .foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 6).padding(.bottom, 2)
    }

    @ViewBuilder
    private func column(_ rows: [ListItem]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { idx, item in
                switch item {
                case .header(let title): groupHeader(title)
                case .issue(let issue):
                    if idx > 0, rows[idx - 1].issue != nil { Divider() }
                    row(issue)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .top)
    }

    @ViewBuilder
    private func header(total: Int) -> some View {
        let brand = HStack(spacing: 6) {
            Image(systemName: "checklist").foregroundStyle(.tint).widgetAccentable()
            Text(displayName(entry.name, fallback: "Issues")).font(.headline).lineLimit(1).minimumScaleFactor(0.7)
            Text("\(total)").font(.subheadline).foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
        HStack(spacing: 6) {
            if let site = entry.site {
                Link(destination: filterURL(site: site, jql: entry.jql)) { brand.contentShape(Rectangle()) }
            } else { brand }
            if entry.pages > 1 {
                PageNav(key: entry.pageKey, page: entry.page, pages: entry.pages,
                        tint: .accentColor, fill: Color.primary.opacity(0.1))
                    .widgetAccentable()
            }
        }
        .padding(.bottom, 4)
    }

    private func statusColor(_ category: String) -> Color {
        switch category { case "done": .green; case "indeterminate": .blue; default: .orange }
    }

    private func priorityColor(_ symbol: String) -> Color {
        symbol.hasPrefix("chevron.up") ? .red : symbol == "equal" ? .orange : .blue
    }


    /// Assignee icon: the downloaded avatar, else initials, else a placeholder person.

    @ViewBuilder
    private func advanceButton(_ i: JiraIssue) -> some View {
        if entry.quickActions, nextCategory(after: i.statusCategory) != nil {
            Button(intent: AdvanceIssueIntent(issueKey: i.key, category: i.statusCategory)) {
                Image(systemName: "arrow.right.circle.fill").font(.system(size: 16)).foregroundStyle(.tint)
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func assigneeBadge(_ i: JiraIssue) -> some View {
        if entry.showAssignee {
            let size: CGFloat = roomy ? 22 : 18
            if let data = entry.avatars[i.key], let img = NSImage(data: data) {
                Image(nsImage: img).resizable().widgetAccentedRenderingMode(.desaturated)
                    .scaledToFill().frame(width: size, height: size).clipShape(Circle())
            } else if let a = i.assigneeInitials {
                Text(a).font(.system(size: size * 0.42, weight: .bold)).foregroundStyle(Color.white)
                    .frame(width: size, height: size).background(Color.accentColor, in: Circle())
            } else {
                Image(systemName: "person.crop.circle.dashed").font(.system(size: size * 0.9))
                    .foregroundStyle(Color.secondary).frame(width: size, height: size)
            }
        }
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
            assigneeBadge(i)
            advanceButton(i)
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
