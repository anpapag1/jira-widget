import AppIntents
import WidgetKit
import JiraKit

enum SortChoice: String, AppEnum, CaseIterable {
    case jira, dueDate, priority, status

    var label: String {
        switch self { case .jira: "Jira order (default)"; case .dueDate: "Due date"; case .priority: "Priority"; case .status: "Status" }
    }

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sort by"
    static let caseDisplayRepresentations: [SortChoice: DisplayRepresentation] = [
        .jira: "Jira order (from the JQL)",
        .dueDate: "Due date",
        .priority: "Priority",
        .status: "Status",
    ]

    var order: IssueSort { IssueSort(rawValue: rawValue) ?? .jira }
}

enum LayoutStyle: String, AppEnum, CaseIterable {
    case automatic, list, summary

    var label: String {
        switch self { case .automatic: "Automatic (default)"; case .list: "Issue list"; case .summary: "Summary with chart" }
    }

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Layout"
    static let caseDisplayRepresentations: [LayoutStyle: DisplayRepresentation] = [
        .automatic: "Automatic (small: summary, others: list)",
        .list: "Issue list",
        .summary: "Summary with chart",
    ]
}

struct SelectFilterIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Jira filter"
    static let description = IntentDescription("Choose the JQL query, theme and layout this widget shows.")

    @Parameter(title: "JQL", description: "The Jira query that picks the tickets, for example: assignee = currentUser() AND resolution = Unresolved", default: "assignee = currentUser() AND resolution = Unresolved ORDER BY priority DESC, updated DESC")
    var jql: String

    @Parameter(title: "Name", description: "Shown as the widget title. Leave empty for the default.", default: "")
    var name: String

    // Dropdowns are plain strings with an options list: enum parameters are not
    // stored by macOS for ad-hoc signed (sideloaded) builds, strings are.
    @Parameter(title: "Theme", description: "App default follows the theme chosen in the Jira Widget app.", optionsProvider: ThemeOptions())
    var themeName: String?

    @Parameter(title: "Layout", description: "Automatic shows a summary card in small widgets and a ticket list in the rest.", optionsProvider: LayoutOptions())
    var layoutName: String?

    @Parameter(title: "Sort by", description: "How the tickets are ordered. Jira order keeps the ORDER BY of the query.", optionsProvider: SortOptions())
    var sortName: String?

    @Parameter(title: "Group by status", description: "Adds a heading for each status.", default: false)
    var groupByStatus: Bool

    @Parameter(title: "Show assignee icon", description: "Show each ticket's assignee avatar (or initials) in the list.", default: false)
    var showAssignee: Bool

    @Parameter(title: "Quick status change", description: "Adds a button on each ticket that moves it to the next status in Jira.", default: false)
    var quickActions: Bool

    var theme: WidgetTheme {
        WidgetTheme.resolve(label: themeName, appDefault: PreferencesStore.forBundle().load().defaultTheme)
    }
    var sort: SortChoice { SortChoice.allCases.first { $0.label == sortName } ?? .jira }
    var layout: LayoutStyle { LayoutStyle.allCases.first { $0.label == layoutName } ?? .automatic }
}

struct ThemeOptions: DynamicOptionsProvider {
    func results() async throws -> [String] { [WidgetTheme.appDefaultLabel] + WidgetTheme.allCases.map(\.label) }
}
struct SortOptions: DynamicOptionsProvider {
    func results() async throws -> [String] { SortChoice.allCases.map(\.label) }
}
struct LayoutOptions: DynamicOptionsProvider {
    func results() async throws -> [String] { LayoutStyle.allCases.map(\.label) }
}
