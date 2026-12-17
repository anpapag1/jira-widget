import WidgetKit
import JiraKit

let widgetStore = CredentialStore(accessGroup: Bundle.main.object(forInfoDictionaryKey: "KeychainGroup") as? String)

struct JiraEntry: TimelineEntry {
    let date: Date
    let jql: String
    let site: URL?
    let content: WidgetContent
    var layout: LayoutStyle = .automatic
    var name: String = ""
    var showAssignee: Bool = false
    var groupByStatus: Bool = false
    var quickActions: Bool = false
    var look: WidgetLook = .jira
    var theme: WidgetTheme = .jiraBlue
    var avatars: [String: Data] = [:]
    var history: [Int] = []
    var page: Int = 0
    var pages: Int = 1
    var pageKey: String = ""
}

struct JiraTimelineProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> JiraEntry {
        sample()
    }

    private func sample() -> JiraEntry {
        let issues = [
            JiraIssue(key: "WEB-142", summary: "Redesign the checkout flow", status: "In Progress", statusCategory: "indeterminate", priority: "High", assigneeInitials: "AP", dueDate: nil),
            JiraIssue(key: "WEB-138", summary: "Fix login redirect on Safari", status: "To Do", priority: "Medium", assigneeInitials: "AP", dueDate: nil),
            JiraIssue(key: "WEB-131", summary: "Update privacy policy", status: "Done", statusCategory: "done", priority: "Low", assigneeInitials: "AP", dueDate: nil),
        ]
        return JiraEntry(date: .now, jql: defaultJQL, site: nil, content: .issues(issues, total: 12), layout: .automatic, history: [9, 10, 8, 11, 10, 12, 12])
    }

    func snapshot(for configuration: SelectFilterIntent, in context: Context) async -> JiraEntry {
        context.isPreview ? sample() : await entry(for: configuration, family: context.family)
    }

    func timeline(for configuration: SelectFilterIntent, in context: Context) async -> Timeline<JiraEntry> {
        let e = await entry(for: configuration, family: context.family)
        return Timeline(entries: [e], policy: .after(e.date.addingTimeInterval(15 * 60)))
    }

    private func entry(for cfg: SelectFilterIntent, family: WidgetFamily) async -> JiraEntry {
        let perPage = rowLimit(for: family)
        let isList = cfg.layout == .list || (cfg.layout == .automatic && family != .systemSmall)
        let fetchLimit = isList ? 30 : 1
        var content = await loadContent(jql: cfg.jql, rowLimit: fetchLimit, store: widgetStore) { JiraClient(credentials: $0) }
        if case .issues(let list, let total) = content {
            content = .issues(sortIssues(list, by: cfg.sort.order), total: total)
        }
        let jql = effectiveJQL(cfg.jql)
        let key = stableKey(jql)
        var history: [Int] = []
        var page = 0, pages = 1
        let pageKey = "\(key).\(family.rawValue)"
        switch content {
        case .issues(let issues, let total):
            history = HistoryStore().record(count: total, key: key, now: .now)
            if isList {
                pages = PageStore.pageCount(items: buildItems(issues, groupByStatus: cfg.groupByStatus).count, perPage: perPage)
                PageStore().setPages(pages, key: pageKey)
                page = PageStore().current(key: pageKey)
            }
        case .empty: history = HistoryStore().record(count: 0, key: key, now: .now)
        case .error: break
        }
        var avatars: [String: Data] = [:]
        if cfg.showAssignee, isList, case .issues(let all, _) = content, let creds = widgetStore.load() {
            let visible = buildItems(all, groupByStatus: cfg.groupByStatus).dropFirst(page * perPage).prefix(perPage).compactMap(\.issue)
            avatars = await fetchAvatars(for: visible, credentials: creds)
        }
        return JiraEntry(date: .now, jql: jql, site: widgetStore.load()?.site, content: content,
                         layout: cfg.layout, name: cfg.name, showAssignee: cfg.showAssignee, groupByStatus: cfg.groupByStatus, quickActions: cfg.quickActions, look: cfg.look, theme: cfg.theme, avatars: avatars, history: history, page: page, pages: pages, pageKey: pageKey)
    }
}
