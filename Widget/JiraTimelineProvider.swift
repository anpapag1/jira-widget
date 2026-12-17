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
        JiraEntry(date: .now, jql: defaultJQL, site: nil, content: .empty)
    }

    func snapshot(for configuration: SelectFilterIntent, in context: Context) async -> JiraEntry {
        await entry(for: configuration, family: context.family)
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
        return JiraEntry(date: .now, jql: cfg.jql, site: widgetStore.load()?.site, content: content)
    }
}
