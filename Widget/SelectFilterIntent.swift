import AppIntents
import WidgetKit
import JiraKit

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

    @Parameter(title: "Layout", default: .automatic)
    var layout: LayoutStyle
}
