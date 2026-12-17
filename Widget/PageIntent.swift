import AppIntents
import WidgetKit
import JiraKit

/// Pages a widget's list up or down. Runs in the widget extension when a pager arrow is tapped.
struct PageIntent: AppIntent {
    static let title: LocalizedStringResource = "Change page"
    static let isDiscoverable = false

    @Parameter(title: "Key") var key: String
    @Parameter(title: "Delta") var delta: Int

    init() {}
    init(key: String, delta: Int) { self.key = key; self.delta = delta }

    func perform() async throws -> some IntentResult {
        PageStore().move(key: key, delta: delta)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
