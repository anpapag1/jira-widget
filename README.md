<p align="center">
  <img src="docs/images/banner.png" alt="Jira Widget" width="100%">
</p>

# Jira Widget — Your JQL, right on your Mac desktop

![Swift](https://img.shields.io/badge/Swift-6-F05138?style=flat&logo=swift&logoColor=white)
![WidgetKit](https://img.shields.io/badge/WidgetKit-SwiftUI-0A84FF?style=flat&logo=apple&logoColor=white)
![macOS](https://img.shields.io/badge/macOS-15%2B-000000?style=flat&logo=macos&logoColor=white)
![Jira Cloud](https://img.shields.io/badge/Jira-Cloud-0052CC?style=flat&logo=jira&logoColor=white)
![Tests](https://img.shields.io/badge/Tests-66_passing-2EA043?style=flat)
![License](https://img.shields.io/badge/License-MIT-purple?style=flat)

<p align="center">
  <img src="docs/images/showcase.png" alt="Large, medium and small Jira widgets in different themes" width="100%">
</p>

---

Checking Jira means opening a tab, waiting for the board to load, and clicking through to the one filter you actually care about.
Most days I only want to know what is on my plate right now, and that is a glance, not a browser session.

Jira Widget puts that glance on the desktop. Write a JQL query, pick a size and a theme, and the results sit next to your other widgets,
refreshing on their own. Click a ticket and it opens in Jira.

---

## Overview

Jira Widget is a native macOS app made of two parts: a **WidgetKit extension** that shows the tickets, and a small **menu bar app**
that holds your Jira login, the settings window and the notifications. There is no server in between. The widget talks straight to
the Jira Cloud REST API with your email and an API token, and the token stays on your Mac.

Every widget you place is configured on its own. Right-click it, choose *Edit Widget*, and give it a JQL query, a name, a theme and
a sort order. One widget can show your sprint, another your bugs, a third whatever is due this week.

---

## Features

**Any JQL, per widget:** each widget runs its own query, with its own name, so the desktop can hold as many views of Jira as you like.

**Five sizes:** small, medium, large, extra large (two columns) and extra large portrait (macOS 27 and later). Small defaults to a summary card with a big count and a sparkline; the rest show a ticket list.

**Thirteen themes:** Jira Blue (follows light and dark), Midnight, Forest, Sunset, Graphite, Rose, Ocean, Lavender, Mono Light, Mono Dark, Sand, Mint, or *Native macOS* (system fonts and colors, with accent and tinted rendering). Choose one per widget in Edit Widget, or set a default in the app's *Appearance* settings and leave widgets on *App default* so they all follow it.

**Paging:** widgets cannot scroll, so the header carries previous and next buttons with a page counter.

**Sort and group:** keep Jira's order or sort by due date, priority or status, and optionally group the list under status headings.

**Assignee icons:** show each ticket's avatar, with initials as a fallback.

**Quick status change:** an arrow button on a ticket moves it To Do, In Progress, Done through Jira's own transitions. It is off by default because it edits real tickets.

**Notifications:** the menu bar app checks your assigned tickets every ten minutes and notifies you about new assignments and tickets due today. Click one and it opens in Jira.

**Menu bar app:** no Dock icon, starts at login, one click to settings, refresh or Jira.

---

## Screenshots

### Every size

<p align="center">
  <img src="docs/images/size-small.png" width="170" alt="Small">
  <img src="docs/images/size-medium.png" width="364" alt="Medium">
</p>
<p align="center">
  <img src="docs/images/size-large.png" width="364" alt="Large">
  <img src="docs/images/size-large-grouped.png" width="364" alt="Large, grouped by status">
</p>
<p align="center">
  <img src="docs/images/size-xl.png" width="715" alt="Extra large">
</p>
<p align="center">
  <img src="docs/images/size-portrait.png" width="382" alt="Extra large portrait">
</p>

Small shows a count and a sparkline, medium and large show tickets, extra large splits them into two columns, and extra large portrait (macOS 27 and later) is one tall column.

### Four colors

Each Jira theme in small, medium and large. Pick one per widget in *Edit Widget*.

![Jira Blue](docs/images/colorway-jiraBlue.png)
![Midnight](docs/images/colorway-midnight.png)
![Forest](docs/images/colorway-forest.png)
![Sunset](docs/images/colorway-sunset.png)

### More themes

Graphite, Rose, Ocean, Lavender, Mono Light, Mono Dark, Sand and Mint. The picker in the app's Settings shows a live preview of every theme.

![More themes](docs/images/more-themes.png)

### Native macOS look

The same widget with *Theme* set to *Native macOS*: system fonts and colors, light and dark, and accent tinting.

<p align="center">
  <img src="docs/images/native-light.png" width="364" alt="Native, light">
  <img src="docs/images/native-dark.png" width="364" alt="Native, dark">
</p>

All screenshots use made-up tickets. `tools/snapshots/render.sh` regenerates them.

---

## Install

You need a Mac on macOS 15 or later, Xcode, and a Jira Cloud account.

1. Install the project generator: `brew install xcodegen`
2. In `project.yml`, replace `DEVELOPMENT_TEAM` with your own team ID and change `com.local.jirawidget.k7q2x9` (in the targets and entitlements) to a bundle ID that is unique to you. A free Apple ID works.
3. Run `xcodegen generate`, open `JiraWidget.xcodeproj`, and run the `JiraWidget` scheme.
4. Open Settings from the menu bar icon and enter your Jira site, your email and an [API token](https://id.atlassian.com/manage-profile/security/api-tokens). Press *Test connection*, then *Save*.
5. Right-click the desktop, choose *Edit Widgets*, search for Jira and drag it out. Right-click it and choose *Edit Widget* to set the JQL.

### Download (no Apple Developer account needed)

Grab `JiraWidget.zip` from the [latest release](https://github.com/anpapag1/jira-widget/releases/latest). It is an ad-hoc signed build for Apple Silicon Macs on macOS 15 or later. You can also build it yourself with `scripts/build-sideload.sh`.

1. Unzip it and move `JiraWidget.app` to `/Applications`.
2. Right-click, choose *Open*, then *Open* again. If macOS says the app is damaged, run `xattr -cr /Applications/JiraWidget.app` and try once more.
3. Continue from step 4 above.

> **Note on the sideload build:** Keychain sharing between the app and the widget needs an Apple-signed build, so this version keeps your login in `~/Library/Application Support/JiraWidget/credentials.json` instead (folder `0700`, file `0600`). That is a plain file readable by your user account, which is weaker than the Keychain. I have run this build end to end on one Mac (macOS 27, Apple Silicon): the widget loads, reads the login file and shows tickets. I have not tried it on a second Mac with a downloaded, quarantined copy, so the first-launch steps above are the part most likely to need a tweak.

---

## How it works

```
 menu bar app ── saves login ──▶ Keychain (or private file, sideload build)
                                      │
 WidgetKit extension ◀── reads ───────┘
        │
        ├── POST /rest/api/3/search/jql          your JQL, bounded
        ├── POST /rest/api/3/search/approximate-count   the header count
        └── POST /rest/api/3/issue/{key}/transitions    quick status change
```

The logic lives in `JiraKit`, a plain Swift package with its own tests: the Jira client, JQL handling, sorting and grouping, paging,
the notification planner and the credential store. The widget and the app are thin SwiftUI layers on top of it.

- Widgets reload every 15 minutes, or at once from the menu bar's *Refresh Widgets*.
- Tapping a ticket goes through the app, which only forwards links on your own Jira site to the browser.
- The sparkline on summary cards is built from the counts the widget sees on each refresh, so it fills in over time.
- Avatars are downloaded by the widget itself; your login is only ever sent to your own Jira host, never to an avatar host.

---

## Development

```bash
swift test --package-path JiraKit      # 66 tests
xcodegen generate                      # after adding or removing files
tools/snapshots/render.sh              # README images from sample tickets
```

If macOS keeps showing an old set of widget sizes or options, raise `CURRENT_PROJECT_VERSION` in `project.yml`: macOS caches widget
descriptions per build number.

---

## Status

Working on Jira Cloud. Not covered yet: Jira Server and Data Center, Intel Macs for the sideload build, and any
widget that changes more than a ticket's status. Quick status change and notifications have unit tests, but I have not exercised them
against every Jira workflow, so try quick status change on a throwaway ticket first.

---

## License

MIT. See [LICENSE](LICENSE).
