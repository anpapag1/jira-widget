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

private func entry(theme: WidgetTheme, name: String = "", layout: LayoutStyle = .automatic,
                   assignee: Bool = false, group: Bool = false) -> JiraEntry {
    JiraEntry(date: .now, jql: defaultJQL, site: nil, content: .issues(issues, total: 12), layout: layout, name: name,
              showAssignee: assignee, groupByStatus: group, quickActions: false, theme: theme,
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
            if e.theme == .native { NativeWidgetView(entry: e) } else { JiraWidgetView(entry: e) }
        }
        .environment(\.familyOverride, family)
        .padding(16)
        .frame(width: s.width, height: s.height)
        .background {
            if e.theme == .native {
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

/// A widget at its exact size: transparent outside the rounded corners, no padding, no shadow (for design tools).
@MainActor
private struct Bare: View {
    let e: JiraEntry
    let family: WidgetFamily
    let dark: Bool

    var body: some View {
        let s = size(family)
        Group {
            if e.theme == .native { NativeWidgetView(entry: e) } else { JiraWidgetView(entry: e) }
        }
        .environment(\.familyOverride, family)
        .padding(16)
        .frame(width: s.width, height: s.height)
        .background {
            if e.theme == .native { Rectangle().fill(dark ? Color(white: 0.17) : Color(white: 0.96)) }
            else { Rectangle().fill(e.theme.palette.surface) }
        }
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .environment(\.colorScheme, dark ? .dark : .light)
    }
}

@MainActor
private func renderFigmaAssets(to out: URL, iconDir: URL) {
    try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
    let themes: [(WidgetTheme, String, String)] = [(.jiraBlue, "jira-blue", "My sprint"), (.midnight, "midnight", "On call"),
                                                    (.forest, "forest", "Backlog"), (.sunset, "sunset", "Release 4.2"), (.native, "native", ""),
                                                    (.graphite, "graphite", "Triage"), (.rose, "rose", "Design"), (.ocean, "ocean", "Platform"),
                                                    (.lavender, "lavender", "Research"), (.monoLight, "mono-light", "Inbox"), (.monoDark, "mono-dark", "Night shift"),
                                                    (.sand, "sand", "Roadmap"), (.mint, "mint", "Fresh")]
    for (t, label, name) in themes {
        for (f, fname) in [(WidgetFamily.systemSmall, "small"), (.systemMedium, "medium"), (.systemLarge, "large")] {
            save(Bare(e: entry(theme: t, name: name, assignee: true), family: f, dark: false), "widget-\(label)-\(fname)", in: out)
        }
    }
    save(Bare(e: entry(theme: .native, assignee: true), family: .systemMedium, dark: true), "widget-native-dark-medium", in: out)
    save(Bare(e: entry(theme: .native, assignee: true), family: .systemLarge, dark: true), "widget-native-dark-large", in: out)
    save(Bare(e: entry(theme: .jiraBlue, name: "My sprint", assignee: true), family: .systemExtraLarge, dark: false), "widget-jira-blue-xl", in: out)
    if #available(macOS 27, *) {
        save(Bare(e: entry(theme: .jiraBlue, name: "My sprint", assignee: true), family: .systemExtraLargePortrait, dark: false), "widget-jira-blue-portrait", in: out)
    }
    save(IconArt(size: 512, dir: iconDir).padding(0), "app-icon", in: out)
    save(IconArt(size: 412, dir: iconDir).padding(50), "app-icon-1024", in: out)
}

@MainActor
private func renderAll() {
    if CommandLine.arguments.count > 2 {
        renderFigmaAssets(to: URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true),
                          iconDir: URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true))
        return
    }
    let dir = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "out", isDirectory: true)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

    save(Banner(dir: dir), "banner", in: dir)
    save(Showcase(), "showcase", in: dir)
    for (t, n) in [(WidgetTheme.jiraBlue, "My sprint"), (.midnight, "On call"), (.forest, "Backlog"), (.sunset, "Release 4.2")] {
        save(Colorway(theme: t, name: n), "colorway-\(t.rawValue)", in: dir)
    }
    save(MoreThemes(), "more-themes", in: dir)
    save(Card(e: entry(theme: .jiraBlue, assignee: true), family: .systemMedium, dark: false), "size-medium", in: dir)
    save(Card(e: entry(theme: .jiraBlue, assignee: true), family: .systemLarge, dark: false), "size-large", in: dir)
    // Sizes (Jira blue)
    save(Card(e: entry(theme: .jiraBlue), family: .systemSmall, dark: false), "size-small", in: dir)
    save(Card(e: entry(theme: .jiraBlue, assignee: true, group: true), family: .systemLarge, dark: false), "size-large-grouped", in: dir)
    save(Card(e: entry(theme: .jiraBlue, assignee: true), family: .systemExtraLarge, dark: false), "size-xl", in: dir)
    if #available(macOS 27, *) {
        save(Card(e: entry(theme: .jiraBlue, assignee: true), family: .systemExtraLargePortrait, dark: false), "size-portrait", in: dir)
    }
    // Native style
    save(Card(e: entry(theme: .native), family: .systemMedium, dark: false), "native-light", in: dir)
    save(Card(e: entry(theme: .native), family: .systemMedium, dark: true), "native-dark", in: dir)
}

/// The app icon redrawn sharply from its source layers (App/AppIcon.icon).
@MainActor
private struct IconArt: View {
    let size: CGFloat
    let dir: URL

    private func layer(_ name: String) -> some View {
        Group {
            if let img = NSImage(contentsOf: dir.appendingPathComponent("../../App/AppIcon.icon/Assets/\(name)")) {
                Image(nsImage: img).resizable().scaledToFit()
            }
        }
        .frame(width: size, height: size).scaleEffect(1.22)
        .shadow(color: .black.opacity(0.35), radius: size * 0.03, y: size * 0.02)
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.2237, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.31, green: 0.56, blue: 0.98), Color(red: 0.09, green: 0.41, blue: 0.86)],
                                     startPoint: .top, endPoint: .bottom))
            layer("layers.png")
            layer("card.png")
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.2237, style: .continuous))
        .shadow(color: Color(red: 0.09, green: 0.41, blue: 0.86).opacity(0.35), radius: size * 0.06, y: size * 0.04)
    }
}

/// Flat logo lockup, in the style of the other repos' banners.
@MainActor
private struct Banner: View {
    let dir: URL
    private let ink = Color(red: 0.09, green: 0.17, blue: 0.30)
    private let blue = Color(red: 0.09, green: 0.41, blue: 0.86)

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 56, style: .continuous).fill(Color(red: 0.95, green: 0.97, blue: 1.0))
            RoundedRectangle(cornerRadius: 56, style: .continuous).strokeBorder(blue, lineWidth: 14)
            HStack(spacing: 46) {
                IconArt(size: 210, dir: dir)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 0) {
                        Text("Jira").foregroundStyle(ink)
                        Text("Widget").foregroundStyle(blue)
                    }
                    .font(.system(size: 120, weight: .heavy, design: .rounded))
                    Text("J Q L   O N   Y O U R   D E S K T O P")
                        .font(.system(size: 26, weight: .bold)).foregroundStyle(ink).padding(.leading, 6)
                }
            }
        }
        .frame(width: 1024, height: 360)
    }
}

/// Large, medium and small widgets laid out tidily.
@MainActor
private struct Showcase: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 44, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.90, green: 0.94, blue: 1.0), Color(red: 0.80, green: 0.88, blue: 0.99)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            HStack(alignment: .top, spacing: 0) {
                Card(e: entry(theme: .jiraBlue, name: "My sprint", assignee: true), family: .systemLarge, dark: false)
                VStack(alignment: .leading, spacing: 0) {
                    Card(e: entry(theme: .sunset, name: "Release 4.2", assignee: true), family: .systemMedium, dark: false)
                    HStack(spacing: 0) {
                        Card(e: entry(theme: .forest, name: "Backlog"), family: .systemSmall, dark: false)
                        Card(e: entry(theme: .midnight, name: "On call"), family: .systemSmall, dark: false)
                    }
                }
            }
            .padding(24)
        }
        .frame(width: 1040, height: 520)
    }
}

/// One row per theme: small, medium and large side by side.
@MainActor
private struct MoreThemes: View {
    private let items: [(WidgetTheme, String)] = [
        (.graphite, "Triage"), (.rose, "Design"), (.ocean, "Platform"), (.lavender, "Research"),
        (.monoLight, "Inbox"), (.monoDark, "Night shift"), (.sand, "Roadmap"), (.mint, "Fresh"),
    ]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<4, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(0..<2, id: \.self) { col in
                        let item = items[row * 2 + col]
                        Card(e: entry(theme: item.0, name: item.1, assignee: true), family: .systemMedium, dark: false)
                    }
                }
            }
        }
    }
}

private struct Colorway: View {
    let theme: WidgetTheme
    let name: String

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            Card(e: entry(theme: theme), family: .systemSmall, dark: false)
            Card(e: entry(theme: theme, name: name, assignee: true), family: .systemMedium, dark: false)
            Card(e: entry(theme: theme, name: name, assignee: true), family: .systemLarge, dark: false)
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
