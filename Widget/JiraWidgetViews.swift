import SwiftUI
import WidgetKit
import JiraKit

private let utc = TimeZone(identifier: "UTC")!

struct JiraWidgetView: View {
    let entry: JiraEntry
    @Environment(\.widgetFamily) private var widgetFamily
    @Environment(\.familyOverride) private var familyOverride
    private var family: WidgetFamily { familyOverride ?? widgetFamily }
    @Environment(\.widgetRenderingMode) private var renderingMode
    private var accented: Bool { renderingMode != .fullColor }

    private var big: Bool { family.isRoomy }
    private var portrait: Bool { family.isExtraLargePortrait }
    private var pal: JiraPalette { entry.theme.palette }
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
            Image(systemName: system).font(.title2).foregroundStyle(pal.blue)
            Text(text).font(.callout).foregroundStyle(pal.subtle).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: summary card (count + sparkline)

    @ViewBuilder
    private func summary(total: Int, top: JiraIssue?) -> some View {
        let label = displayName(entry.name, fallback: entry.jql == defaultJQL ? "My Issues" : "Issues")
        let wide = family != .systemSmall
        let content = (portrait ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(alignment: .bottom, spacing: 12))) {
            VStack(alignment: .leading, spacing: 0) {
                JiraMark().frame(width: 30, height: 30)
                Spacer(minLength: 0)
                Text("\(total)").font(.system(size: wide ? 56 : 48, weight: .regular)).foregroundStyle(pal.text)
                    .minimumScaleFactor(0.6).lineLimit(1)
                Text(label).font(.system(size: wide ? 19 : 15, weight: .regular)).foregroundStyle(pal.text)
            }
            if wide {
                Sparkline(values: entry.history.count > 1 ? entry.history : [total, total], color: pal.blue)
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
        let per = rowLimit(for: family)
        let shown = Array(buildItems(issues, groupByStatus: entry.groupByStatus).dropFirst(entry.page * per).prefix(per))
        VStack(alignment: .leading, spacing: 0) {
            header
            rowsBody(shown)
            Spacer(minLength: 0)
            if big { footer }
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
            .foregroundStyle(pal.subtle).frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 6).padding(.bottom, 2)
    }

    @ViewBuilder
    private func column(_ rows: [ListItem]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { idx, item in
                switch item {
                case .header(let title): groupHeader(title)
                case .issue(let issue):
                    if idx > 0, rows[idx - 1].issue != nil { pal.divider.frame(height: 1).opacity(accented ? 0.35 : 1) }
                    row(issue)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .top)
    }

    @ViewBuilder
    private var header: some View {
        let brand = HStack(spacing: 8) {
            JiraMark().frame(width: big ? 26 : 22, height: big ? 26 : 22)
            Text(displayName(entry.name, fallback: "Jira")).font(.system(size: big ? 21 : 18, weight: .semibold))
                .foregroundStyle(pal.text).lineLimit(1).minimumScaleFactor(0.7)
            Spacer(minLength: 0)
        }
        HStack(spacing: 6) {
            if let site = entry.site {
                Link(destination: filterURL(site: site, jql: entry.jql)) { brand.contentShape(Rectangle()) }
            } else { brand }
            if entry.pages > 1 {
                PageNav(key: entry.pageKey, page: entry.page, pages: entry.pages,
                        tint: pal.blue, fill: accented ? Color.primary.opacity(0.18) : pal.blue.opacity(0.12))
            }
        }
        .padding(.bottom, big ? 6 : 3)
    }

    @ViewBuilder
    private var footer: some View {
        let content = Text("Open Jira").font(.system(size: 13, weight: .semibold)).foregroundStyle(pal.blue)
            .frame(maxWidth: .infinity).padding(.top, 4)
        if let site = entry.site { Link(destination: site) { content.contentShape(Rectangle()) } } else { content }
    }

    @ViewBuilder
    private func pill(_ i: JiraIssue) -> some View {
        let c = pal.status(i.statusCategory)
        let label = Text(i.status)
            .font(.system(size: big ? 11 : 10, weight: .semibold))
            .lineLimit(1)
            .padding(.horizontal, big ? 9 : 8).padding(.vertical, 3)
        if accented {
            // Out of focus / tinted: colors flatten to one tint, so use text plus a faint fill.
            label.foregroundStyle(.primary).background(Color.primary.opacity(0.22), in: Capsule())
        } else {
            label.foregroundStyle(c.pillFG).background(c.pillBG, in: Capsule())
        }
    }


    /// Assignee icon: the downloaded avatar, else initials, else a placeholder person.

    @ViewBuilder
    private func advanceButton(_ i: JiraIssue) -> some View {
        if entry.quickActions, nextCategory(after: i.statusCategory) != nil {
            Button(intent: AdvanceIssueIntent(issueKey: i.key, category: i.statusCategory)) {
                Image(systemName: "arrow.right.circle.fill").font(.system(size: 16)).foregroundStyle(pal.blue)
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func assigneeBadge(_ i: JiraIssue) -> some View {
        if entry.showAssignee {
            let size: CGFloat = big ? 22 : 18
            if let data = entry.avatars[i.key], let img = NSImage(data: data) {
                Image(nsImage: img).resizable().widgetAccentedRenderingMode(.desaturated)
                    .scaledToFill().frame(width: size, height: size).clipShape(Circle())
            } else if let a = i.assigneeInitials {
                Text(a).font(.system(size: size * 0.42, weight: .bold)).foregroundStyle(Color.white)
                    .frame(width: size, height: size).background(pal.avatar, in: Circle())
            } else {
                Image(systemName: "person.crop.circle.dashed").font(.system(size: size * 0.9))
                    .foregroundStyle(pal.subtle).frame(width: size, height: size)
            }
        }
    }

    @ViewBuilder
    private func row(_ i: JiraIssue) -> some View {
        let c = pal.status(i.statusCategory)
        let content = HStack(spacing: 9) {
            RoundedRectangle(cornerRadius: 3).fill(c.dot).frame(width: 11, height: 11)
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    Text(i.key).font(.system(size: big ? 13 : 12, weight: .bold)).foregroundStyle(pal.text)
                    if let p = Jira.priority(i.priority) {
                        Image(systemName: p.symbol).font(.system(size: 8, weight: .heavy)).foregroundStyle(p.color)
                    }
                    if let d = i.dueDate {
                        Text(d, format: Date.FormatStyle(timeZone: utc).month(.abbreviated).day())
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(isOverdue(d, now: entry.date) ? pal.overdue : pal.subtle)
                    }
                }
                Text(i.summary).font(.system(size: big ? 11 : 10.5)).foregroundStyle(pal.text.opacity(0.85)).lineLimit(1)
            }
            Spacer(minLength: 4)
            assigneeBadge(i)
            advanceButton(i)
            pill(i)
        }
        .padding(.vertical, big ? 5 : 4)
        if let site = entry.site {
            Link(destination: browseURL(site: site, key: i.key)) { content.contentShape(Rectangle()) }
        } else { content }
    }
}
