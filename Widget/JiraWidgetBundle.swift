import SwiftUI
import WidgetKit
import JiraKit

@main
struct JiraWidgetBundle: WidgetBundle {
    var body: some Widget {
        JiraFilterWidget()
        JiraNativeWidget()
    }
}

struct JiraFilterWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "JiraFilterWidget", intent: SelectFilterIntent.self,
                               provider: JiraTimelineProvider()) { entry in
            JiraWidgetView(entry: entry)
                .containerBackground(for: .widget) { entry.theme.palette.surface }
        }
        .configurationDisplayName("Jira filter")
        .description("Shows the results of a JQL query.")
        .supportedFamilies(supportedWidgetFamilies())
    }
}

struct JiraNativeWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "JiraNativeWidget", intent: SelectFilterIntent.self,
                               provider: JiraTimelineProvider()) { entry in
            NativeWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Jira filter (native look)")
        .description("The same JQL results in the standard macOS widget style.")
        .supportedFamilies(supportedWidgetFamilies())
    }
}
