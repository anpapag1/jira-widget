import AppIntents
import WidgetKit
import JiraKit

/// Moves one ticket to its next status. Runs in the widget extension when a row's advance button is tapped.
struct AdvanceIssueIntent: AppIntent {
    static let title: LocalizedStringResource = "Advance ticket"
    static let isDiscoverable = false

    @Parameter(title: "Issue key") var issueKey: String
    @Parameter(title: "Status category") var category: String

    init() {}
    init(issueKey: String, category: String) { self.issueKey = issueKey; self.category = category }

    func perform() async throws -> some IntentResult {
        if let creds = widgetStore.load() {
            _ = try? await JiraClient(credentials: creds).advance(issueKey: issueKey, from: category)
        }
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
