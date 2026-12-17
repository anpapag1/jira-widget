import SwiftUI

enum WidgetTheme: String, CaseIterable, Identifiable {
    case jiraBlue, midnight, forest, sunset, native
    case graphite, rose, ocean, lavender, monoLight, monoDark, sand, mint

    var id: String { rawValue }

    /// Name shown in Edit Widget, which stores the chosen option as plain text.
    static let appDefaultLabel = "App default"

    var label: String {
        switch self {
        case .jiraBlue: "Jira Blue"; case .midnight: "Midnight"; case .forest: "Forest"
        case .sunset: "Sunset"; case .native: "Native macOS"; case .graphite: "Graphite"
        case .rose: "Rose"; case .ocean: "Ocean"; case .lavender: "Lavender"
        case .monoLight: "Mono Light"; case .monoDark: "Mono Dark"; case .sand: "Sand"; case .mint: "Mint"
        }
    }

    /// What a widget shows: its own choice, else the app-wide default, else Jira Blue.
    static func resolve(label: String?, appDefault: String?) -> WidgetTheme {
        if let label, let t = allCases.first(where: { $0.label == label }) { return t }
        return appDefault.flatMap(WidgetTheme.init(rawValue:)) ?? .jiraBlue
    }

    var palette: JiraPalette {
        switch self {
        case .jiraBlue: .jiraBlue
        case .midnight: .midnight
        case .forest: .forest
        case .sunset: .sunset
        case .native: .nativePreview   // widgets use system colors; this is only for previews
        case .graphite: .graphite
        case .rose: .rose
        case .ocean: .ocean
        case .lavender: .lavender
        case .monoLight: .monoLight
        case .monoDark: .monoDark
        case .sand: .sand
        case .mint: .mint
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
        blue: c(0xA5B4FF), avatar: c(0x5B54E6), text: c(0xEDEBFF), subtle: c(0x9A97C9), divider: c(0x2B2766), overdue: c(0xFF8FA3),
        surface: grad(0x060818, 0x1B1050),
        todo: (c(0xFFC46B), c(0x3A2A1C), c(0xFFD08A)),
        inProgress: (c(0x9C8CFF), c(0x2D2470), c(0xC2B8FF)),
        done: (c(0x4FE3B5), c(0x113B3A), c(0x86F0CF)))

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

    // MARK: more themes

    private static func tone(_ accent: UInt32, avatar: UInt32, text: UInt32, subtle: UInt32, divider: UInt32, overdue: UInt32,
                             top: UInt32, bottom: UInt32,
                             todo: StatusColors, inProgress: StatusColors, done: StatusColors) -> JiraPalette {
        JiraPalette(blue: c(accent), avatar: c(avatar), text: c(text), subtle: c(subtle), divider: c(divider, divider == 0xFFFFFF ? 0.22 : 1), overdue: c(overdue),
                    surface: grad(top, bottom), todo: todo, inProgress: inProgress, done: done)
    }

    private static let lightTodo: StatusColors = (c(0xE56910), c(0xFDE3C2), c(0xB35A0A))
    private static let lightDone: StatusColors = (c(0x2E9B52), c(0xCBEBD7), c(0x1E7B45))

    static let nativePreview = tone(0x007AFF, avatar: 0x007AFF, text: 0x1D1D1F, subtle: 0x6E6E73, divider: 0xD6D6DA, overdue: 0xC9372C,
        top: 0xF2F2F4, bottom: 0xE6E6EA,
        todo: (c(0xE56910), c(0xFDE3C2), c(0xB35A0A)), inProgress: (c(0x007AFF), c(0xCFE3FF), c(0x0A5FCC)), done: lightDone)

    static let graphite = tone(0x9DB2D6, avatar: 0x5B6B8C, text: 0xE8E9EB, subtle: 0x8E9097, divider: 0x34363B, overdue: 0xFF7A70,
        top: 0x26272B, bottom: 0x17181A,
        todo: (c(0xF2B35A), c(0x3A3220), c(0xF5C877)), inProgress: (c(0x8FB0E8), c(0x26324A), c(0xB3CBF2)), done: (c(0x7FD6A3), c(0x1F3A2B), c(0x9BE5BB)))

    static let rose = tone(0xD6336C, avatar: 0xD6336C, text: 0x4A1D2B, subtle: 0x8A5A68, divider: 0xF0C9D2, overdue: 0xC9372C,
        top: 0xFFF1F3, bottom: 0xFCE0E6,
        todo: lightTodo, inProgress: (c(0xD6336C), c(0xFAC9D6), c(0xA81F52)), done: lightDone)

    static let ocean = tone(0x5CE1E6, avatar: 0x1B8FB0, text: 0xEAF8FB, subtle: 0x9CC7D6, divider: 0xFFFFFF, overdue: 0xFF9E8F,
        top: 0x0E5A7A, bottom: 0x0A3B58,
        todo: (c(0xFFC15E), c(0xFFFFFF, 0.15), c(0xFFD38A)), inProgress: (c(0x5CE1E6), c(0xFFFFFF, 0.15), c(0xA6F0F3)), done: (c(0x7CF2B0), c(0xFFFFFF, 0.15), c(0xA8F7CB)))

    static let lavender = tone(0x6C4DD8, avatar: 0x6C4DD8, text: 0x2E1F5C, subtle: 0x6E5FA0, divider: 0xD3C7F2, overdue: 0xC9372C,
        top: 0xF3EEFF, bottom: 0xE3D9FB,
        todo: lightTodo, inProgress: (c(0x6C4DD8), c(0xD9CFF7), c(0x4D31B0)), done: lightDone)

    static let monoLight = tone(0x111111, avatar: 0x111111, text: 0x111111, subtle: 0x6B6B6B, divider: 0xDADADA, overdue: 0xB3261E,
        top: 0xFAFAFA, bottom: 0xEDEDED,
        todo: (c(0x8A8A8A), c(0xE4E4E4), c(0x444444)), inProgress: (c(0x111111), c(0xD6D6D6), c(0x111111)), done: (c(0x4A4A4A), c(0xE0E0E0), c(0x222222)))

    static let monoDark = tone(0xFFFFFF, avatar: 0x3A3A3A, text: 0xF2F2F2, subtle: 0x9A9A9A, divider: 0x2A2A2A, overdue: 0xFF8A80,
        top: 0x1C1C1C, bottom: 0x0B0B0B,
        todo: (c(0xBDBDBD), c(0x2B2B2B), c(0xD0D0D0)), inProgress: (c(0xFFFFFF), c(0x3A3A3A), c(0xFFFFFF)), done: (c(0x8E8E8E), c(0x262626), c(0xB5B5B5)))

    static let sand = tone(0xB7791F, avatar: 0xB7791F, text: 0x4A3B1F, subtle: 0x8A7650, divider: 0xE3D3AE, overdue: 0xC9372C,
        top: 0xFBF4E6, bottom: 0xF1E4C8,
        todo: lightTodo, inProgress: (c(0xB7791F), c(0xEBD6A6), c(0x7F5313)), done: lightDone)

    static let mint = tone(0x12A072, avatar: 0x12A072, text: 0x0F3D2E, subtle: 0x4F8A74, divider: 0xB9E5D2, overdue: 0xC9372C,
        top: 0xE9FBF3, bottom: 0xD2F4E4,
        todo: lightTodo, inProgress: (c(0x12A072), c(0xBFEBD7), c(0x0B7653)), done: (c(0x1E7B45), c(0xC4EBD3), c(0x1E7B45)))
}
