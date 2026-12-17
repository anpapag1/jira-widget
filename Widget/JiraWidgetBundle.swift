import SwiftUI
import WidgetKit
import JiraKit

@main
struct JiraWidgetBundle: WidgetBundle {
    var body: some Widget {
        JiraFilterWidget()
    }
}

struct JiraFilterWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "JiraFilterWidget", intent: SelectFilterIntent.self,
                               provider: JiraTimelineProvider()) { entry in
            Group {
                if entry.look == .native { NativeWidgetView(entry: entry) }
                else { JiraWidgetView(entry: entry) }
            }
            .containerBackground(for: .widget) {
                if entry.look == .native { Rectangle().fill(.fill.tertiary) }
                else { Rectangle().fill(entry.theme.palette.surface) }
            }
        }
        .configurationDisplayName("Jira filter")
        .description("Shows the results of a JQL query, in Jira or native macOS style.")
        .supportedFamilies(supportedWidgetFamilies())
    }
}
