import SwiftUI
import AppKit
import ServiceManagement
import WidgetKit
import UserNotifications
import JiraKit

@main
struct JiraWidgetApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    // All UI is driven by the AppDelegate (status item + settings window).
    var body: some Scene {
        Settings { EmptyView() }
    }
}

enum LoginItem {
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    static func set(_ on: Bool) {
        do { on ? try SMAppService.mainApp.register() : try SMAppService.mainApp.unregister() }
        catch { NSLog("Login item change failed: \(error.localizedDescription)") }
    }

    /// Turn "Start at Login" on once, the first time the app runs. After that the user's choice stands.
    static func enableOnFirstLaunch() {
        let key = "didSetUpLoginItem"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)
        set(true)
    }
}

/// Owns the menu bar item and the settings window. Also receives widget taps: macOS hands them to
/// the containing app, which forwards links on the user's own Jira site to the default browser.
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, UNUserNotificationCenterDelegate {
    private var statusItem: NSStatusItem?
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            let image = NSImage(named: "MenuBarIcon")
            image?.size = NSSize(width: 18, height: 18)
            image?.isTemplate = true
            button.image = image
            button.imagePosition = .imageOnly
            button.toolTip = "Jira Widget"
        }
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        statusItem = item

        if sharedStore.load() == nil { openSettings() }
        LoginItem.enableOnFirstLaunch()

        UNUserNotificationCenter.current().delegate = self
        NotificationMonitor.shared.start()
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    /// Clicking a notification opens the ticket (only on the saved Jira site).
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        if let s = response.notification.request.content.userInfo["url"] as? String, let url = URL(string: s) {
            await MainActor.run { AppDelegate.handleWidgetURL(url) }
        }
    }

    // MARK: menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        menu.addItem(item("Settings…", #selector(openSettings), key: ","))
        menu.addItem(item("Refresh Widgets", #selector(refreshWidgets)))
        if sharedStore.load() != nil { menu.addItem(item("Open Jira", #selector(openJira))) }
        menu.addItem(.separator())
        let login = item("Start at Login", #selector(toggleLogin))
        login.state = LoginItem.isEnabled ? .on : .off
        menu.addItem(login)
        menu.addItem(.separator())
        menu.addItem(item("Quit Jira Widget", #selector(NSApplication.terminate(_:)), key: "q", target: NSApp))
    }

    private func item(_ title: String, _ action: Selector, key: String = "", target: AnyObject? = nil) -> NSMenuItem {
        let i = NSMenuItem(title: title, action: action, keyEquivalent: key)
        i.target = target ?? self
        return i
    }

    @objc private func refreshWidgets() { WidgetCenter.shared.reloadAllTimelines() }

    @objc private func openJira() {
        if let site = sharedStore.load()?.site { NSWorkspace.shared.open(site) }
    }

    @objc private func toggleLogin() { LoginItem.set(!LoginItem.isEnabled) }

    @objc func openSettings() {
        if settingsWindow == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: SettingsView().frame(width: 460)))
            w.title = "Jira Widget"
            w.styleMask = [.titled, .closable, .miniaturizable]
            w.isReleasedWhenClosed = false
            w.center()
            settingsWindow = w
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    // MARK: widget taps

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls { Self.handleWidgetURL(url) }
    }

    static func handleWidgetURL(_ url: URL) {
        guard url.scheme == "https",
              let host = url.host,
              let site = sharedStore.load()?.site.host,
              host == site else { return }
        NSWorkspace.shared.open(url)
    }
}
