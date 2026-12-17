import AppIntents
import WidgetKit
import JiraKit

struct SelectFilterIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Jira filter"
    static let description = IntentDescription("Choose the JQL query this widget shows.")

    @Parameter(title: "JQL", default: "assignee = currentUser() AND resolution = Unresolved ORDER BY priority DESC, updated DESC")
    var jql: String
}
