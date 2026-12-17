import Foundation
import UserNotifications
import JiraKit

/// Polls the user's assigned, unresolved tickets and posts macOS notifications for new
/// assignments and tickets due today. Runs inside the menu bar app.
@MainActor
final class NotificationMonitor {
    static let shared = NotificationMonitor()
    private static let enabledKey = "notificationsEnabled"
    private static let stateKey = "notificationState"
    private var timer: Timer?

    var isEnabled: Bool { UserDefaults.standard.bool(forKey: Self.enabledKey) }

    func start() {
        timer?.invalidate()
        guard isEnabled else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 10 * 60, repeats: true) { _ in
            Task { @MainActor in await NotificationMonitor.shared.check() }
        }
        Task { await check() }
    }

    /// Returns false if macOS notification permission was refused.
    func setEnabled(_ on: Bool) async -> Bool {
        if on {
            let granted = (try? await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound])) ?? false
            guard granted else { return false }
            UserDefaults.standard.removeObject(forKey: Self.stateKey)   // fresh baseline
        }
        UserDefaults.standard.set(on, forKey: Self.enabledKey)
        if on { start() } else { timer?.invalidate(); timer = nil }
        return true
    }

    func check() async {
        guard isEnabled, let creds = sharedStore.load() else { return }
        let jql = "assignee = currentUser() AND resolution = Unresolved ORDER BY updated DESC"
        guard let result = try? await JiraClient(credentials: creds).search(jql: jql, maxResults: 100) else { return }
        let old = UserDefaults.standard.data(forKey: Self.stateKey).flatMap { try? JSONDecoder().decode(NotificationState.self, from: $0) }
        let plan = planNotifications(current: result.issues, state: old, now: .now)
        if let data = try? JSONEncoder().encode(plan.state) { UserDefaults.standard.set(data, forKey: Self.stateKey) }
        for n in plan.notifications {
            let content = UNMutableNotificationContent()
            content.title = n.title
            content.body = n.body
            content.sound = .default
            if normalizeSiteURL(creds.site.absoluteString) != nil, isValidIssueKey(n.issueKey) {
                content.userInfo = ["url": browseURL(site: creds.site, key: n.issueKey).absoluteString]
            }
            try? await UNUserNotificationCenter.current().add(
                UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
        }
    }
}
