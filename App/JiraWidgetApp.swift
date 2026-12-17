import SwiftUI
import AppKit
import JiraKit

@main
struct JiraWidgetApp: App {
    var body: some Scene {
        Window("Jira Widget", id: "settings") {
            SettingsView()
                .frame(width: 460)
                .onOpenURL(perform: handleWidgetURL)
        }
        .windowResizability(.contentSize)
    }
}

/// macOS hands widget taps to the containing app. Forward links on the user's own Jira site
/// to the default browser, then get out of the way.
private func handleWidgetURL(_ url: URL) {
    guard url.scheme == "https",
          let host = url.host,
          let site = sharedStore.load()?.site.host,
          host == site else { return }
    NSWorkspace.shared.open(url)
    DispatchQueue.main.async { NSApp.hide(nil) }
}
