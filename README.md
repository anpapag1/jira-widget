# Jira Widget

Native macOS widget (small, medium, large) that shows the results of a JQL query from Jira Cloud.

## Setup
1. `brew install xcodegen`, then `xcodegen generate` in this folder.
2. Open `JiraWidget.xcodeproj` in Xcode, add your Apple ID under Settings > Accounts, and pick your team under Signing & Capabilities for both targets.
3. Run the `JiraWidget` scheme. Enter site, email and an API token (https://id.atlassian.com/manage-profile/security/api-tokens) and press Test connection, then Save.
4. Add the widget from the macOS widget gallery and edit it to set the JQL.

## Tests
`swift test --package-path JiraKit`

## Layouts
Edit a widget to set its JQL and layout: Automatic (small = summary, others = list), Issue list, or Summary with chart. The chart is built from the counts the widget sees on each refresh, so it fills in over time.

## Widgets
- **Jira filter**: one widget with a Style option in Edit Widget: Jira (colored cards, themes) or Native macOS (system fonts and colors, accent/tinted modes).

Taps: macOS delivers widget links to the app, which forwards links on your own Jira site to the browser and hides itself.

## Paging and icon
- List widgets fetch up to 30 issues and show a page at a time. Widgets can't scroll, so the header has previous/next buttons and a page counter.
- The app icon is a layered Icon Composer file (`App/AppIcon.icon`): macOS renders the glass, dark and tinted versions itself.

## Menu bar app
The app runs as a menu bar item only (no Dock icon) and starts at login. The menu has Settings, Refresh Widgets, Open Jira, Start at Login and Quit. Install a build with:
`killall JiraWidget; cp -R ~/Library/Developer/Xcode/DerivedData/JiraWidget-*/Build/Products/Debug/JiraWidget.app ~/Applications/ && open ~/Applications/JiraWidget.app`

## Widget options and sizes
- Edit Widget: JQL, Name (custom title), Show assignee icon, Style (Jira or Native macOS), Theme (Jira Blue, Midnight, Forest, Sunset; Jira style only), Quick status change, Sort by, Group by status, Layout.
- Sizes: small, medium, large, extra large (two columns) and extra large portrait (macOS 27+).
- If macOS shows an old set of sizes in the gallery, bump `CURRENT_PROJECT_VERSION` in `project.yml`, regenerate and reinstall; macOS caches widget descriptions per build number.

## Notifications and quick actions
- Settings > General > "Notify me about my tickets": the menu bar app checks your assigned, unresolved tickets every 10 minutes and notifies for new assignments and tickets due today (first run only records a baseline). Clicking a notification opens the ticket.
- Quick status change: an arrow button on each row moves the ticket To Do > In Progress > Done through Jira's transitions. It edits tickets in Jira.

## Sharing a ready-made build (no Apple Developer account)
`scripts/build-sideload.sh` creates `dist/JiraWidget.zip`, an ad-hoc signed build for Apple Silicon Macs (macOS 15+).

Install on another Mac:
1. Unzip and move `JiraWidget.app` to `/Applications` (or `~/Applications`).
2. First launch: right-click the app, choose Open, then Open again. If macOS says it's damaged, run `xattr -cr /Applications/JiraWidget.app` and retry.
3. Open Settings from the menu bar icon, enter your Jira site, email and API token.
4. Right-click the desktop, Edit Widgets, search "Jira".

Differences from the signed build: the login is stored in `~/Library/Application Support/JiraWidget/credentials.json` (folder 0700, file 0600, readable by your user) instead of the Keychain, because Keychain sharing between the app and widget needs an Apple-signed build. The app itself isn't sandboxed; the widget is, with read access to that one folder.
