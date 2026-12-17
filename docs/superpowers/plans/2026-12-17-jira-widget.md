# Jira Desktop Widget Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A native macOS WidgetKit widget (small, medium, large) that lists the results of a per-widget JQL query from Jira Cloud.

**Architecture:** A Swift package `JiraKit` holds all logic (models, client, credential store) and is unit-tested with `swift test`. A host app target stores credentials in a shared Keychain group; a widget extension target reads them, takes the JQL from an AppIntent, and fetches in its timeline provider. The Xcode project is generated from `project.yml` with XcodeGen.

**Tech Stack:** Swift 6.4, SwiftUI, WidgetKit, AppIntents, URLSession, Security (Keychain), XcodeGen, XCTest.

**Spec:** `docs/2026-12-17-jira-widget-design.md`

## Global Constraints

- Jira Cloud only; auth is HTTP Basic `email:apiToken`; endpoint `POST https://<site>/rest/api/3/search/jql`.
- Requested fields: `summary,status,priority,assignee,duedate`.
- Row counts by family: small 1, medium 4, large 8 (`maxResults`).
- Timeline refresh: next entry 15 minutes after the current one.
- Default JQL: `assignee = currentUser() AND resolution = Unresolved ORDER BY priority DESC, updated DESC`.
- Tap on an issue opens `https://<site>/browse/<KEY>`; tap on the header opens `https://<site>/issues/?jql=<url-encoded jql>`.
- Credentials only in Keychain (shared access group); never in UserDefaults, logs or the bundle.
- Read-only widget; no transitions, no editing.
- Bundle IDs: `com.local.JiraWidget` (app), `com.local.JiraWidget.Widget` (extension). Keychain group suffix `com.local.JiraWidget`.
- macOS deployment target 15.0.

## Review Focus

- Site URL typed as `https://acme.atlassian.net/` or `acme.atlassian.net`: both must normalize to `https://acme.atlassian.net` (Task 1).
- Issue with null assignee, null priority and no due date: row still renders (Task 1).
- Zero results: widget shows "No issues" with the count 0, not an empty tile (Task 4).
- HTTP 401 and HTTP 400 (bad JQL): distinct readable messages, Jira's error text surfaced for 400 (Task 2).
- Offline / timeout: "Can't reach Jira" message, no crash (Task 2).
- JQL containing quotes, `&` and non-ASCII characters: sent intact in the JSON body and correctly encoded in the header link (Tasks 2, 4).
- Very long summaries: truncated to the row, never overflow the widget (Task 4).

---

### Task 1: Package, models and site-URL normalization

**Files:**
- Create: `JiraWidget/JiraKit/Package.swift` (library `JiraKit`, test target `JiraKitTests`, macOS 15)
- Create: `JiraWidget/JiraKit/Sources/JiraKit/Models.swift`
- Create: `JiraWidget/JiraKit/Sources/JiraKit/SiteURL.swift`
- Test: `JiraWidget/JiraKit/Tests/JiraKitTests/ModelsTests.swift`, `SiteURLTests.swift`

**Interfaces:**
- Produces:
  - `struct JiraIssue: Equatable, Sendable { let key: String; let summary: String; let status: String; let priority: String?; let assigneeInitials: String?; let dueDate: Date? }`
  - `struct SearchResult: Equatable, Sendable { let issues: [JiraIssue]; let total: Int? }`
  - `func parseSearchResponse(_ data: Data) throws -> SearchResult`
  - `func normalizeSiteURL(_ raw: String) -> URL?`

- [ ] **Step 1:** `git init` in `JiraWidget/` and add a `.gitignore` for `.build/`, `*.xcodeproj`, `DerivedData/`, `.DS_Store`.
- [ ] **Step 2: Write failing tests.**
  - `testParsesFullIssue`: canned JSON (`issues[0].key == "ABC-1"`, `fields.summary`, `fields.status.name`, `fields.priority.name`, `fields.assignee.displayName == "Ada Lovelace"`, `fields.duedate == "2026-12-20"`) yields key `ABC-1`, initials `AL`, due date 2026-12-20.
  - `testParsesIssueWithNulls`: `assignee`, `priority`, `duedate` are `null` → those properties are `nil`, summary kept.
  - `testParsesEmptyIssues`: `{"issues":[]}` → `issues.isEmpty`.
  - `testNormalizeSiteURL`: `"acme.atlassian.net"`, `"https://acme.atlassian.net/"`, `" https://acme.atlassian.net "` all equal `URL(string: "https://acme.atlassian.net")`; `""` and `"not a url"` return nil.
- [ ] **Step 3:** Run `swift test --package-path JiraWidget/JiraKit`. Expected: FAIL (symbols undefined).
- [ ] **Step 4:** Implement the models, `parseSearchResponse` (Codable DTOs private to the file; `duedate` parsed as `yyyy-MM-dd` in UTC) and `normalizeSiteURL` (trim, add `https://` if no scheme, drop path and trailing slash, require a non-empty host).
- [ ] **Step 5:** Run the tests. Expected: PASS.
- [ ] **Step 6:** Commit `feat: JiraKit models and site URL normalization`.

### Task 2: JiraClient with error mapping

**Files:**
- Create: `JiraWidget/JiraKit/Sources/JiraKit/JiraClient.swift`
- Create: `JiraWidget/JiraKit/Sources/JiraKit/JiraError.swift`
- Test: `JiraWidget/JiraKit/Tests/JiraKitTests/JiraClientTests.swift`

**Interfaces:**
- Consumes: `SearchResult`, `parseSearchResponse` (Task 1).
- Produces:
  - `struct Credentials: Equatable, Sendable { let site: URL; let email: String; let apiToken: String }`
  - `protocol HTTPTransport: Sendable { func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) }` plus `URLSessionTransport` (15 s timeout).
  - `enum JiraError: Error, Equatable { case noCredentials, unauthorized, badQuery(String), offline, server(Int), decoding }` with `var userMessage: String`.
  - `struct JiraClient { init(credentials: Credentials, transport: HTTPTransport = URLSessionTransport()); func search(jql: String, maxResults: Int) async throws -> SearchResult }`

- [ ] **Step 1: Write failing tests** using a stub `HTTPTransport` that records the request and returns canned responses.
  - `testRequestShape`: method POST, URL `<site>/rest/api/3/search/jql`, `Authorization: Basic base64("email:token")`, JSON body has `jql` equal to the input exactly (test with `summary ~ "a & b" AND text ~ "Ελλάδα"`), `maxResults`, and `fields == ["summary","status","priority","assignee","duedate"]`.
  - `test401` → `JiraError.unauthorized`.
  - `test400SurfacesJiraMessage`: body `{"errorMessages":["Error in the JQL Query: ..."]}` → `.badQuery` carrying that first message.
  - `testURLErrorMapsToOffline` (transport throws `URLError(.notConnectedToInternet)` and `.timedOut`) → `.offline`.
  - `test500` → `.server(500)`.
- [ ] **Step 2:** Run `swift test`. Expected: FAIL.
- [ ] **Step 3:** Implement. Build the body with `JSONSerialization` so quotes and non-ASCII stay intact. `userMessage` strings: "Add your Jira login in the JiraWidget app", "Jira rejected the login (check email and API token)", the Jira text for `.badQuery`, "Can't reach Jira", "Jira error <code>", "Unexpected response from Jira".
- [ ] **Step 4:** Run tests. Expected: PASS.
- [ ] **Step 5:** Commit `feat: JiraClient with error mapping`.

### Task 3: Shared Keychain credential store

**Files:**
- Create: `JiraWidget/JiraKit/Sources/JiraKit/CredentialStore.swift`
- Test: `JiraWidget/JiraKit/Tests/JiraKitTests/CredentialStoreTests.swift`

**Interfaces:**
- Consumes: `Credentials` (Task 2).
- Produces: `struct CredentialStore { init(service: String = "com.local.JiraWidget", accessGroup: String? = nil); func save(_ c: Credentials) throws; func load() -> Credentials?; func clear() }`. The app and widget pass the real access group (`$(TeamIdentifierPrefix)com.local.JiraWidget`); tests pass `nil` with a unique service name.

- [ ] **Step 1: Write failing test** `testSaveLoadClearRoundTrip` (save, load equals, clear, load is nil) and `testSaveOverwrites`. Use a `UUID()` service name and clear in `tearDown`.
- [ ] **Step 2:** Run. Expected: FAIL.
- [ ] **Step 3:** Implement with `SecItemAdd`/`SecItemUpdate`/`SecItemCopyMatching` generic-password items; store the three fields as one JSON blob; set `kSecUseDataProtectionKeychain` true.
- [ ] **Step 4:** Run. Expected: PASS.
- [ ] **Step 5:** Commit `feat: keychain credential store`.

### Task 4: Xcode project, host app and widget

**Files:**
- Create: `JiraWidget/project.yml` (XcodeGen: app target `JiraWidget`, app-extension target `JiraWidgetExtension`, both depend on local package `JiraKit`; both entitlements include `keychain-access-groups` = `$(AppIdentifierPrefix)com.local.JiraWidget`; app sandbox on with `com.apple.security.network.client`)
- Create: `JiraWidget/App/JiraWidgetApp.swift`, `App/SettingsView.swift`
- Create: `JiraWidget/Widget/JiraWidgetBundle.swift`, `Widget/SelectFilterIntent.swift`, `Widget/JiraTimelineProvider.swift`, `Widget/JiraWidgetViews.swift`
- Test: `JiraWidget/JiraKit/Tests/JiraKitTests/WidgetStateTests.swift` (pure logic below)

**Interfaces:**
- Consumes: `JiraClient`, `JiraError`, `CredentialStore`, `Credentials`, `JiraIssue`, `normalizeSiteURL`.
- Produces (in JiraKit so they are testable):
  - `enum WidgetContent: Equatable { case issues([JiraIssue], total: Int), empty, error(String) }`
  - `func loadContent(jql: String, rowLimit: Int, store: CredentialStore, transportFactory: (Credentials) -> JiraClient) async -> WidgetContent`
  - `func browseURL(site: URL, key: String) -> URL` and `func filterURL(site: URL, jql: String) -> URL` (percent-encodes `&`, quotes, non-ASCII).
  - In the widget target: `struct SelectFilterIntent: WidgetConfigurationIntent { @Parameter(title: "JQL", default: defaultJQL) var jql: String }`.

- [ ] **Step 1: Write failing tests** for `loadContent` and the URL helpers.
  - `testLoadContentNoCredentials` → `.error("Add your Jira login in the JiraWidget app")`.
  - `testLoadContentZeroResults` → `.empty`.
  - `testLoadContentMapsError` (client throws `.unauthorized`) → `.error` with that error's `userMessage`.
  - `testLoadContentReturnsIssuesAndTotal`.
  - `testBrowseURL` → `https://acme.atlassian.net/browse/ABC-1`.
  - `testFilterURLEncodesSpecials` for `summary ~ "a & b" AND text ~ "Ελλάδα"`: result parses back to the same `jql` query-item value.
- [ ] **Step 2:** Run `swift test`. Expected: FAIL.
- [ ] **Step 3:** Implement `loadContent` and the URL helpers in `JiraKit/Sources/JiraKit/WidgetContent.swift`.
- [ ] **Step 4:** Run `swift test`. Expected: all PASS.
- [ ] **Step 5: Host app.** `SettingsView` has fields for site, email, API token (`SecureField`), a "Save" button (normalizes the site, saves to `CredentialStore`) and "Test connection" (runs `search(jql: "ORDER BY created DESC", maxResults: 1)` and shows the result or `userMessage`). Link to `https://id.atlassian.com/manage-profile/security/api-tokens` for creating a token.
- [ ] **Step 6: Widget.** `JiraTimelineProvider: AppIntentTimelineProvider` builds one entry per refresh using `loadContent` with the row limit by family (1/4/8) and returns `.after(now + 15 min)`. Views: small = count + top issue; medium = header + 4 rows; large = header + 8 rows; row shows key, one-line truncated summary, status, priority, initials, due date (red if past). Header and rows use `Link`/`widgetURL` to the URLs above. Error and empty states render the message centered.
- [ ] **Step 7:** Install the generator and build: `brew install xcodegen`, then in `JiraWidget/`: `xcodegen generate && xcodebuild -project JiraWidget.xcodeproj -scheme JiraWidget -destination 'platform=macOS' build`. Expected: `BUILD SUCCEEDED`. (If signing fails, the user sets their Apple ID team once in Xcode; ask via the question tool.)
- [ ] **Step 8:** Commit `feat: host app and widget extension`.

### Task 5: Run it and verify on the Mac

**Files:** none (verification); fixes land in the files above.

- [ ] **Step 1:** Launch the built app, enter the user's Jira site, email and API token (the user types the token; it is never typed by the agent or echoed in logs), press "Test connection". Expected: success message.
- [ ] **Step 2:** Add the widget in each size from the macOS widget gallery, set a JQL through Edit Widget, and confirm the rows match Jira.
- [ ] **Step 3:** Check the Review Focus cases by hand where practical: bad JQL shows Jira's message, Wi-Fi off shows "Can't reach Jira", a filter with zero results shows the empty state.
- [ ] **Step 4:** Commit any fixes, then write a short `README.md` (setup: token link, XcodeGen, Apple ID signing).
