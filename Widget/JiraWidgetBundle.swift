import SwiftUI
import WidgetKit
import JiraKit

@main
struct JiraWidgetBundle: WidgetBundle {
    var body: some Widget { JiraFilterWidget() }
}

struct JiraFilterWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "JiraFilterWidget", intent: SelectFilterIntent.self,
                               provider: JiraTimelineProvider()) { entry in
            JiraWidgetView(entry: entry)
                .containerBackground(for: .widget) { Jira.surface }
        }
        .configurationDisplayName("Jira filter")
        .description("Shows the results of a JQL query.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
