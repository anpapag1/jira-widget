import AppIntents
import WidgetKit
import JiraKit

enum SortChoice: String, AppEnum {
    case jira, dueDate, priority, status

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sort by"
    static let caseDisplayRepresentations: [SortChoice: DisplayRepresentation] = [
        .jira: "Jira order (from the JQL)",
        .dueDate: "Due date",
        .priority: "Priority",
        .status: "Status",
    ]

    var order: IssueSort { IssueSort(rawValue: rawValue) ?? .jira }
}

enum WidgetLook: String, AppEnum {
    case jira, native

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Style"
    static let caseDisplayRepresentations: [WidgetLook: DisplayRepresentation] = [
        .jira: "Jira",
        .native: "Native macOS",
    ]
}

enum LayoutStyle: String, AppEnum {
    case automatic, list, summary

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Layout"
    static let caseDisplayRepresentations: [LayoutStyle: DisplayRepresentation] = [
        .automatic: "Automatic (small: summary, others: list)",
        .list: "Issue list",
        .summary: "Summary with chart",
    ]
}

struct SelectFilterIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Jira filter"
    static let description = IntentDescription("Choose the JQL query and layout this widget shows.")

    @Parameter(title: "JQL", default: "assignee = currentUser() AND resolution = Unresolved ORDER BY priority DESC, updated DESC")
    var jql: String

    @Parameter(title: "Name", description: "Shown as the widget title. Leave empty for the default.", default: "")
    var name: String

    @Parameter(title: "Show assignee icon", description: "Show each ticket's assignee avatar (or initials) in the list.", default: false)
    var showAssignee: Bool

    @Parameter(title: "Style", description: "Jira colors, or the standard macOS widget look.", default: .jira)
    var look: WidgetLook

    @Parameter(title: "Theme", description: "Colors for the Jira style. Ignored in the native style.", default: .jiraBlue)
    var theme: WidgetTheme

    @Parameter(title: "Quick status change", description: "Adds a button on each ticket that moves it to the next status in Jira.", default: false)
    var quickActions: Bool

    @Parameter(title: "Sort by", default: .jira)
    var sort: SortChoice

    @Parameter(title: "Group by status", description: "Adds a heading for each status.", default: false)
    var groupByStatus: Bool

    @Parameter(title: "Layout", default: .automatic)
    var layout: LayoutStyle
}
