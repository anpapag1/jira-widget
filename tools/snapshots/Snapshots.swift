// Renders README images from fictional sample tickets. Run: tools/snapshots/render.sh
import SwiftUI
import WidgetKit
import JiraKit

private func day(_ offset: Int) -> Date {
    var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "UTC")!
    return c.date(byAdding: .day, value: offset, to: c.startOfDay(for: .now))!
}

private let issues: [JiraIssue] = [
    JiraIssue(key: "WEB-142", summary: "Redesign the checkout flow", status: "In Progress", statusCategory: "indeterminate", priority: "High", assigneeInitials: "AP", dueDate: day(0)),
    JiraIssue(key: "WEB-138", summary: "Fix login redirect on Safari", status: "To Do", priority: "Highest", assigneeInitials: "MK", dueDate: day(-2)),
    JiraIssue(key: "API-77", summary: "Rate limit the export endpoint", status: "In Progress", statusCategory: "indeterminate", priority: "Medium", assigneeInitials: "JS", dueDate: day(3)),
    JiraIssue(key: "WEB-131", summary: "Update privacy policy", status: "Done", statusCategory: "done", priority: "Low", assigneeInitials: "AP", dueDate: nil),
    JiraIssue(key: "OPS-23", summary: "Rotate staging credentials", status: "To Do", priority: "Medium", assigneeInitials: "LD", dueDate: day(6)),
    JiraIssue(key: "API-81", summary: "Document webhook retries", status: "To Do", priority: "Low", assigneeInitials: "AP", dueDate: nil),
    JiraIssue(key: "WEB-150", summary: "Dark mode for the settings page", status: "In Progress", statusCategory: "indeterminate", priority: "Medium", assigneeInitials: "MK", dueDate: day(9)),
    JiraIssue(key: "OPS-27", summary: "Alert on failed nightly backups", status: "To Do", priority: "High", assigneeInitials: "JS", dueDate: nil),
    JiraIssue(key: "WEB-155", summary: "Lazy-load product images", status: "To Do", priority: "Medium", assigneeInitials: "AP", dueDate: day(12)),
    JiraIssue(key: "API-85", summary: "Return 429 with Retry-After", status: "In Progress", statusCategory: "indeterminate", priority: "High", assigneeInitials: "LD", dueDate: day(1)),
    JiraIssue(key: "OPS-31", summary: "Archive old build artifacts", status: "Done", statusCategory: "done", priority: "Low", assigneeInitials: "JS", dueDate: nil),
    JiraIssue(key: "WEB-160", summary: "Add empty state to inbox", status: "To Do", priority: "Low", assigneeInitials: "MK", dueDate: nil),
]

private func entry(look: WidgetLook, theme: WidgetTheme, name: String = "", layout: LayoutStyle = .automatic,
                   assignee: Bool = false, group: Bool = false) -> JiraEntry {
    JiraEntry(date: .now, jql: defaultJQL, site: nil, content: .issues(issues, total: 12), layout: layout, name: name,
              showAssignee: assignee, groupByStatus: group, quickActions: false, look: look, theme: theme,
              history: [7, 9, 8, 10, 9, 11, 12, 12])
}

private func size(_ f: WidgetFamily) -> CGSize {
    if f.isExtraLargePortrait { return CGSize(width: 382, height: 715) }
    switch f {
    case .systemSmall: return CGSize(width: 170, height: 170)
    case .systemMedium: return CGSize(width: 364, height: 170)
    case .systemLarge: return CGSize(width: 364, height: 382)
    default: return CGSize(width: 715, height: 382)
    }
}

@MainActor
private struct Card: View {
    let e: JiraEntry
    let family: WidgetFamily
    let dark: Bool

    var body: some View {
        let s = size(family)
        Group {
            if e.look == .native { NativeWidgetView(entry: e) } else { JiraWidgetView(entry: e) }
        }
        .environment(\.familyOverride, family)
        .padding(16)
        .frame(width: s.width, height: s.height)
        .background {
            if e.look == .native {
                Rectangle().fill(dark ? Color(white: 0.17) : Color(white: 0.96))
            } else {
                Rectangle().fill(e.theme.palette.surface)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .environment(\.colorScheme, dark ? .dark : .light)
        .shadow(color: .black.opacity(0.25), radius: 14, y: 6)
        .padding(24)
    }
}

@MainActor
private func save<V: View>(_ view: V, _ name: String, in dir: URL) {
    let r = ImageRenderer(content: view)
    r.scale = 2
    guard let img = r.nsImage, let tiff = img.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
          let png = rep.representation(using: .png, properties: [:]) else { print("failed \(name)"); return }
    try? png.write(to: dir.appendingPathComponent(name + ".png"))
    print("wrote \(name)")
}

@MainActor
private func renderAll() {
    let dir = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "out", isDirectory: true)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

    let icon = NSImage(contentsOf: dir.appendingPathComponent("icon.png"))
    save(Banner(icon: icon), "banner", in: dir)
    for (t, n) in [(WidgetTheme.jiraBlue, "My sprint"), (.midnight, "On call"), (.forest, "Backlog"), (.sunset, "Release 4.2")] {
        save(Colorway(theme: t, name: n), "colorway-\(t.rawValue)", in: dir)
    }
    save(Card(e: entry(look: .jira, theme: .jiraBlue, assignee: true), family: .systemMedium, dark: false), "size-medium", in: dir)
    save(Card(e: entry(look: .jira, theme: .jiraBlue, assignee: true), family: .systemLarge, dark: false), "size-large", in: dir)
    // Sizes (Jira blue)
    save(Card(e: entry(look: .jira, theme: .jiraBlue), family: .systemSmall, dark: false), "size-small", in: dir)
    save(Card(e: entry(look: .jira, theme: .jiraBlue, assignee: true, group: true), family: .systemLarge, dark: false), "size-large-grouped", in: dir)
    save(Card(e: entry(look: .jira, theme: .jiraBlue, assignee: true), family: .systemExtraLarge, dark: false), "size-xl", in: dir)
    if #available(macOS 27, *) {
        save(Card(e: entry(look: .jira, theme: .jiraBlue, assignee: true), family: .systemExtraLargePortrait, dark: false), "size-portrait", in: dir)
    }
    // Native style
    save(Card(e: entry(look: .native, theme: .jiraBlue), family: .systemMedium, dark: false), "native-light", in: dir)
    save(Card(e: entry(look: .native, theme: .jiraBlue), family: .systemMedium, dark: true), "native-dark", in: dir)
}

@MainActor
private struct Banner: View {
    let icon: NSImage?

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.05, green: 0.13, blue: 0.33), Color(red: 0.10, green: 0.36, blue: 0.82)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            HStack(spacing: 0) {
                HStack(spacing: 34) {
                    if let icon {
                        Image(nsImage: icon).resizable().frame(width: 210, height: 210)
                            .shadow(color: .black.opacity(0.35), radius: 22, y: 12)
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Jira Widget").font(.system(size: 72, weight: .bold)).foregroundStyle(.white)
                        Text("Your JQL, right on your Mac desktop.").font(.system(size: 28, weight: .medium))
                            .foregroundStyle(.white.opacity(0.85))
                        Text("Native WidgetKit  ·  5 sizes  ·  4 themes  ·  menu bar app").font(.system(size: 20))
                            .foregroundStyle(.white.opacity(0.6)).padding(.top, 6)
                    }
                }
                .padding(.leading, 70)
                Spacer(minLength: 0)
                ZStack {
                    Card(e: entry(look: .jira, theme: .forest, name: "Backlog", assignee: true), family: .systemSmall, dark: false)
                        .offset(x: -190, y: 150).rotationEffect(.degrees(-5))
                    Card(e: entry(look: .jira, theme: .jiraBlue, name: "My sprint", assignee: true), family: .systemMedium, dark: false)
                        .offset(x: 10, y: -110).rotationEffect(.degrees(-3))
                    Card(e: entry(look: .jira, theme: .sunset, name: "Release 4.2", assignee: true), family: .systemMedium, dark: false)
                        .offset(x: 110, y: 130).rotationEffect(.degrees(4))
                }
                .frame(width: 640)
                .padding(.trailing, 70)
            }
        }
        .frame(width: 1600, height: 560)
        .clipped()
    }
}

/// One row per theme: small, medium and large side by side.
@MainActor
private struct Colorway: View {
    let theme: WidgetTheme
    let name: String

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            Card(e: entry(look: .jira, theme: theme), family: .systemSmall, dark: false)
            Card(e: entry(look: .jira, theme: theme, name: name, assignee: true), family: .systemMedium, dark: false)
            Card(e: entry(look: .jira, theme: theme, name: name, assignee: true), family: .systemLarge, dark: false)
        }
    }
}

@main
struct SnapshotMain {
    @MainActor static func main() {
        renderAll()
        exit(0)
    }
}
