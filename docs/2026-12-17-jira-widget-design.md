# Jira desktop widget for macOS: design

Date: 2026-12-17. Status: awaiting approval.

## Intent
A native macOS widget that shows the results of a Jira JQL query on the desktop or in Notification Center, so tickets can be checked at a glance without opening Jira. For personal use on one Mac, Jira Cloud.

## Goals
- Small, medium and large WidgetKit widgets.
- Each widget instance has its own JQL filter, set through "Edit Widget" (AppIntent configuration), so several widgets can show different filters.
- Shows per issue: key, summary, status, priority, assignee initials, due date when set. Total result count in the header.
- Tapping an issue (or the header) opens it (or the filter) in the browser at `https://<site>/browse/<KEY>`.
- Credentials (Jira site URL, account email, API token) entered once in a small host app and stored in a shared Keychain access group.

## Non-goals
- No editing or transitioning issues from the widget (WidgetKit widgets are read-only, tapping only opens links).
- No Jira Server/Data Center, no OAuth flow, no iOS target.
- No menu bar item, no background polling app.
- No App Store distribution.

## Anti-goals
- Credentials must never sit in plain text in UserDefaults, the widget bundle or logs.
- A bad JQL, expired token or offline state must show a readable message in the widget, not a blank tile.

## Constraints
- Xcode 27.3 / Swift 6.4 installed. Signing with a free personal Apple ID team is enough for local use; Keychain sharing needs a team ID.
- WidgetKit refresh is system-scheduled; request about every 15 minutes, no guarantee.
- Jira Cloud auth: HTTP Basic with email + API token against `https://<site>/rest/api/3/search/jql`.

## Approaches considered
- **A. Widget calls Jira directly (chosen):** host app only stores credentials; each widget instance holds its JQL; the timeline provider fetches. Least code, per-widget JQL fits naturally. Cost: depends on network at refresh time.
- B. Host app polls and caches to an App Group, widget reads cache. Works offline, but needs the app running.
- C. B plus a menu bar icon. More to build, drifts from "just a widget".

User picked A.

## Design
- Xcode project `JiraWidget` with two targets: host app `JiraWidget` (SwiftUI, settings window with "Test connection") and widget extension `JiraWidgetExtension`.
- Shared code (Keychain wrapper, `JiraClient`, models) in a small shared Swift package or shared target membership.
- `JiraClient`: one async call, `POST /rest/api/3/search/jql` with fields `summary,status,priority,assignee,duedate`, maxResults sized to the widget family (small 1, medium 4, large 8), returns issues plus total.
- AppIntent `SelectFilterIntent` with a `jql` String parameter and a sensible default (`assignee = currentUser() AND resolution = Unresolved ORDER BY priority DESC, updated DESC`).
- Timeline: one entry now, next refresh in 15 minutes. On error, an entry carrying an error state (no credentials, 401, bad JQL, offline) rendered as a message.
- Views: small = count + top issue; medium = header + 4 rows; large = header + 8 rows. Native system look, light/dark aware.

## Left to the builder
Exact visual styling, priority icons, whether to share code as a package or by target membership, entitlements details, test approach (unit tests for `JiraClient` parsing with canned JSON).
