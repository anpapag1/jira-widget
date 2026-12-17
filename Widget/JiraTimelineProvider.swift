import WidgetKit
import JiraKit

let widgetStore = CredentialStore(accessGroup: Bundle.main.object(forInfoDictionaryKey: "KeychainGroup") as? String)

struct JiraEntry: TimelineEntry {
    let date: Date
    let jql: String
    let site: URL?
    let content: WidgetContent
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
        return JiraEntry(date: .now, jql: defaultJQL, site: nil, content: .issues(issues, total: 12))
    }

    func snapshot(for configuration: SelectFilterIntent, in context: Context) async -> JiraEntry {
        context.isPreview ? sample() : await entry(for: configuration, family: context.family)
    }

    func timeline(for configuration: SelectFilterIntent, in context: Context) async -> Timeline<JiraEntry> {
        let e = await entry(for: configuration, family: context.family)
        return Timeline(entries: [e], policy: .after(e.date.addingTimeInterval(15 * 60)))
    }

    private func entry(for cfg: SelectFilterIntent, family: WidgetFamily) async -> JiraEntry {
        let limit: Int
        switch family {
        case .systemSmall: limit = 1
        case .systemMedium: limit = 4
        default: limit = 8
        }
        let content = await loadContent(jql: cfg.jql, rowLimit: limit, store: widgetStore) { JiraClient(credentials: $0) }
        return JiraEntry(date: .now, jql: effectiveJQL(cfg.jql), site: widgetStore.load()?.site, content: content)
    }
}
