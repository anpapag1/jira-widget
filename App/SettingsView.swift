import SwiftUI
import WidgetKit
import JiraKit

let sharedStore = CredentialStore.forBundle()
let sharedPrefs = PreferencesStore.forBundle()

private enum Status: Equatable {
    case idle, saved, testing
    case ok(String)
    case failed(String)
}

struct SettingsView: View {
    @State private var site = ""
    @State private var email = ""
    @State private var token = ""
    @State private var status: Status = .idle
    @State private var showToken = false
    @State private var atLogin = LoginItem.isEnabled
    @State private var notify = NotificationMonitor.shared.isEnabled
    @State private var notifyDenied = false
    @State private var reloadTask: Task<Void, Never>?
    @State private var defaultTheme = WidgetTheme.jiraBlue

    private let accent = Color(red: 0.09, green: 0.41, blue: 0.86)

    var body: some View {
        ScrollView {
            content
        }
        .frame(height: 680)
        .tint(accent)
        .onAppear(perform: loadExisting)
    }

    private var content: some View {
        VStack(spacing: 16) {
            header
            card("Connection") { connection }
            card("Appearance") { appearance }
            card("General") { general }
            Text("To add a widget: right-click the desktop, choose Edit Widgets and search for Jira. Edit a widget to set its JQL, name, theme and layout.")
                .font(.caption).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(22)
    }

    // MARK: sections

    private var header: some View {
        HStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable().frame(width: 60, height: 60)
            VStack(alignment: .leading, spacing: 2) {
                Text("Jira Widget").font(.title2.weight(.bold))
                Text("Connect your Jira Cloud account to power the widgets.")
                    .font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
        }
    }

    private var connection: some View {
        VStack(alignment: .leading, spacing: 12) {
            field("Jira site") {
                TextField("yourcompany.atlassian.net", text: $site).textFieldStyle(.roundedBorder)
            }
            field("Email") {
                TextField("you@company.com", text: $email).textFieldStyle(.roundedBorder)
            }
            field("API token") {
                HStack(spacing: 6) {
                    Group {
                        if showToken { TextField("Paste your API token", text: $token) }
                        else { SecureField("Paste your API token", text: $token) }
                    }
                    .textFieldStyle(.roundedBorder)
                    Button { showToken.toggle() } label: {
                        Image(systemName: showToken ? "eye.slash" : "eye").frame(width: 20)
                    }
                    .buttonStyle(.borderless)
                    .help(showToken ? "Hide token" : "Show token")
                }
                Link("Create an API token on Atlassian",
                     destination: URL(string: "https://id.atlassian.com/manage-profile/security/api-tokens")!)
                    .font(.caption)
            }

            statusLine

            HStack {
                Button("Test connection") { Task { await test() } }
                    .disabled(status == .testing)
                Spacer()
                Button("Save") { save() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
        }
    }

    @ViewBuilder
    private var statusLine: some View {
        switch status {
        case .idle: EmptyView()
        case .saved: statusRow("checkmark.circle.fill", .green, "Saved. Widgets refreshed.")
        case .testing:
            HStack(spacing: 8) { ProgressView().controlSize(.small); Text("Testing…").font(.callout).foregroundStyle(.secondary) }
        case .ok(let m): statusRow("checkmark.circle.fill", .green, m)
        case .failed(let m): statusRow("exclamationmark.triangle.fill", .red, m)
        }
    }

    private func statusRow(_ symbol: String, _ color: Color, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: symbol).foregroundStyle(color)
            Text(text).font(.callout).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }

    private var appearance: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Default theme. Widgets set to \"App default\" use it and follow when you change it.")
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14, alignment: .top), count: 4), spacing: 14) {
                ForEach(WidgetTheme.allCases) { theme in
                    ThemeTile(theme: theme, selected: theme == defaultTheme) { chooseTheme(theme) }
                }
            }
        }
    }

    private var general: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle("Start at login", isOn: Binding(
                get: { atLogin },
                set: { LoginItem.set($0); atLogin = LoginItem.isEnabled }
            ))
            Toggle("Notify me about my tickets", isOn: Binding(
                get: { notify },
                set: { on in
                    Task {
                        let ok = await NotificationMonitor.shared.setEnabled(on)
                        notify = on && ok
                        notifyDenied = on && !ok
                    }
                }
            ))
            Text(notifyDenied
                 ? "Notifications are blocked. Allow Jira Widget in System Settings > Notifications."
                 : "Alerts when a ticket is assigned to you or is due today. Checked every 10 minutes.")
                .font(.caption).foregroundStyle(notifyDenied ? .red : .secondary)
            HStack {
                Button("Refresh widgets") { WidgetCenter.shared.reloadAllTimelines() }
                Spacer()
                Text(versionText).font(.caption).foregroundStyle(.tertiary)
            }
        }
    }

    // MARK: helpers

    private var versionText: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "Version \(v) (\(b))"
    }

    private func card<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.headline)
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func field<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            content()
        }
    }

    // MARK: actions

    private func chooseTheme(_ theme: WidgetTheme) {
        defaultTheme = theme
        try? sharedPrefs.save(Preferences(defaultTheme: theme.rawValue))
        // macOS throttles reload requests, so wait until the clicking stops and ask once.
        reloadTask?.cancel()
        reloadTask = Task {
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    private func loadExisting() {
        atLogin = LoginItem.isEnabled
        defaultTheme = WidgetTheme(rawValue: sharedPrefs.load().defaultTheme ?? "") ?? .jiraBlue
        guard let c = sharedStore.load() else { return }
        site = (c.site.host() ?? "") + (c.site.port.map { ":\($0)" } ?? "")
        email = c.email; token = c.apiToken
    }

    private func current() -> Credentials? {
        guard let url = normalizeSiteURL(site), !email.isEmpty, !token.isEmpty else {
            status = .failed("Fill in the site, email and API token first.")
            return nil
        }
        return Credentials(site: url, email: email, apiToken: token)
    }

    private func save() {
        guard let c = current() else { return }
        do {
            try sharedStore.save(c)
            WidgetCenter.shared.reloadAllTimelines()
            status = .saved
        } catch {
            status = .failed("Could not save to the Keychain (status \((error as? CredentialStore.KeychainError)?.status ?? 0)).")
        }
    }

    private func test() async {
        guard let c = current() else { return }
        status = .testing
        do {
            let r = try await JiraClient(credentials: c).search(jql: "created >= -3650d ORDER BY created DESC", maxResults: 1)
            status = .ok("Connected. Latest issue: \(r.issues.first?.key ?? "none").")
        } catch let e as JiraError {
            status = .failed(e.userMessage)
        } catch {
            status = .failed(JiraError.offline.userMessage)
        }
    }
}
