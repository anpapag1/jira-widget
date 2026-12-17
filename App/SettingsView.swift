import SwiftUI
import WidgetKit
import JiraKit

let sharedStore = CredentialStore(accessGroup: Bundle.main.object(forInfoDictionaryKey: "KeychainGroup") as? String)

struct SettingsView: View {
    @State private var site = ""
    @State private var email = ""
    @State private var token = ""
    @State private var message = ""
    @State private var busy = false

    var body: some View {
        Form {
            TextField("Jira site", text: $site, prompt: Text("yourcompany.atlassian.net"))
            TextField("Email", text: $email)
            SecureField("API token", text: $token)
            Link("Create an API token", destination: URL(string: "https://id.atlassian.com/manage-profile/security/api-tokens")!)
                .font(.caption)
            HStack {
                Button("Save") { save() }
                Button("Test connection") { Task { await test() } }
                    .disabled(busy)
            }
            if !message.isEmpty {
                Text(message).font(.callout).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
        .onAppear(perform: loadExisting)
    }

    private func loadExisting() {
        guard let c = sharedStore.load() else { return }
        site = (c.site.host() ?? "") + (c.site.port.map { ":\($0)" } ?? ""); email = c.email; token = c.apiToken
    }

    private func current() -> Credentials? {
        guard let url = normalizeSiteURL(site), !email.isEmpty, !token.isEmpty else {
            message = "Fill in site, email and API token."
            return nil
        }
        return Credentials(site: url, email: email, apiToken: token)
    }

    private func save() {
        guard let c = current() else { return }
        do {
            try sharedStore.save(c)
            WidgetCenter.shared.reloadAllTimelines()
            message = "Saved."
        } catch { message = "Could not save to Keychain (status \((error as? CredentialStore.KeychainError)?.status ?? 0))." }
    }

    private func test() async {
        guard let c = current() else { return }
        busy = true; defer { busy = false }
        do {
            let r = try await JiraClient(credentials: c).search(jql: "created >= -3650d ORDER BY created DESC", maxResults: 1)
            message = "Connected. Latest issue: \(r.issues.first?.key ?? "none")."
        } catch let e as JiraError { message = e.userMessage }
        catch { message = JiraError.offline.userMessage }
    }
}
