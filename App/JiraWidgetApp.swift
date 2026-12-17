import SwiftUI

@main
struct JiraWidgetApp: App {
    var body: some Scene {
        Window("Jira Widget", id: "settings") {
            SettingsView()
                .frame(width: 460)
        }
        .windowResizability(.contentSize)
    }
}
