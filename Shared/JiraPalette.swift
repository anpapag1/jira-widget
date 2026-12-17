import SwiftUI
import AppIntents

enum WidgetTheme: String, AppEnum, CaseIterable {
    case jiraBlue, midnight, forest, sunset, native

    var label: String {
        switch self {
        case .jiraBlue: "Jira Blue"; case .midnight: "Midnight"; case .forest: "Forest"
        case .sunset: "Sunset"; case .native: "Native macOS"
        }
    }

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Theme"
    static let caseDisplayRepresentations: [WidgetTheme: DisplayRepresentation] = [
        .jiraBlue: "Jira Blue (follows light/dark)",
        .midnight: "Midnight",
        .forest: "Forest",
        .sunset: "Sunset",
        .native: "Native macOS",
    ]

    var palette: JiraPalette {
        switch self {
        case .jiraBlue: .jiraBlue
        case .midnight: .midnight
        case .forest: .forest
        case .sunset: .sunset
        case .native: .jiraBlue   // not used: the native view uses system colors
        }
    }
}

typealias StatusColors = (dot: Color, pillBG: Color, pillFG: Color)

struct JiraPalette {
    let blue: Color          // accent: counts, buttons, links
    let avatar: Color        // assignee badge fill (white initials sit on it)
    let text: Color
    let subtle: Color
    let divider: Color
    let overdue: Color
    let surface: LinearGradient
    let todo: StatusColors
    let inProgress: StatusColors
    let done: StatusColors

    func status(_ category: String) -> StatusColors {
        switch category {
        case "done": done
        case "indeterminate": inProgress
        default: todo
        }
    }

    private static func c(_ hex: UInt32, _ a: Double = 1) -> Color {
        Color(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
              blue: Double(hex & 0xFF) / 255, opacity: a)
    }

    private static func grad(_ top: UInt32, _ bottom: UInt32) -> LinearGradient {
        LinearGradient(colors: [c(top), c(bottom)], startPoint: .top, endPoint: .bottom)
    }

    static let jiraBlue = JiraPalette(
        blue: Jira.blue, avatar: Jira.blue, text: Jira.text, subtle: Jira.subtle, divider: Jira.divider, overdue: Jira.overdue,
        surface: Jira.surface,
        todo: Jira.status("new"), inProgress: Jira.status("indeterminate"), done: Jira.status("done"))

    static let midnight = JiraPalette(
        blue: c(0x5AA2FF), avatar: c(0x2F6FD6), text: c(0xE6EDF8), subtle: c(0x8FA1BC), divider: c(0x22314D), overdue: c(0xFF7A70),
        surface: grad(0x0B1220, 0x0F1B33),
        todo: (c(0xFFB54D), c(0x3A2D14), c(0xFFC26B)),
        inProgress: (c(0x4C9AFF), c(0x16315E), c(0x8DBBFF)),
        done: (c(0x35D18A), c(0x14382A), c(0x6BE3AC)))

    static let forest = JiraPalette(
        blue: c(0x5BE0A5), avatar: c(0x1F9D6E), text: c(0xE3F3EA), subtle: c(0x8DB5A2), divider: c(0x1D4034), overdue: c(0xFF8A7A),
        surface: grad(0x0E2A22, 0x0A1F19),
        todo: (c(0xF2B35A), c(0x3B3216), c(0xF5C877)),
        inProgress: (c(0x4FD1C5), c(0x12403B), c(0x7FE6DC)),
        done: (c(0x6EE7A0), c(0x17452F), c(0x86EDB0)))

    static let sunset = JiraPalette(
        blue: c(0xFFFFFF), avatar: c(0xFFFFFF, 0.3), text: c(0xFFFFFF), subtle: c(0xFFFFFF, 0.78), divider: c(0xFFFFFF, 0.25), overdue: c(0xFFE08A),
        surface: grad(0xF2784B, 0xB8346F),
        todo: (c(0xFFD166), c(0xFFFFFF, 0.22), c(0xFFFFFF)),
        inProgress: (c(0xFFFFFF), c(0xFFFFFF, 0.22), c(0xFFFFFF)),
        done: (c(0xB8F2C8), c(0xFFFFFF, 0.22), c(0xFFFFFF)))
}
