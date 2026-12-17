import SwiftUI
import AppKit

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let hex = isDark ? dark : light
            return NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
                           green: CGFloat((hex >> 8) & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        })
    }
}

enum Jira {
    static let blue = Color(light: 0x1868DB, dark: 0x579DFF)
    static let text = Color(light: 0x172B4D, dark: 0xE6EBF2)
    static let subtle = Color(light: 0x626F86, dark: 0x8C9BAB)
    static let divider = Color(light: 0xE4E8F0, dark: 0x2A3140)
    static let overdue = Color(light: 0xC9372C, dark: 0xF87168)
    static let surface = LinearGradient(
        colors: [Color(light: 0xF6F8FE, dark: 0x161B26), Color(light: 0xEAEFFB, dark: 0x10141D)],
        startPoint: .top, endPoint: .bottom)

    /// Status colors by Jira status category key: new / indeterminate / done.
    static func status(_ category: String) -> (dot: Color, pillBG: Color, pillFG: Color) {
        switch category {
        case "done":
            (Color(light: 0x2E9B52, dark: 0x2BE06A), Color(light: 0xCBEBD7, dark: 0x1A3D2A), Color(light: 0x1E7B45, dark: 0x46D183))
        case "indeterminate":
            (Color(light: 0x1868DB, dark: 0x2F7BF5), Color(light: 0xD3E2FB, dark: 0x1F3A6B), Color(light: 0x1D5FD0, dark: 0x6EA4F5))
        default:
            (Color(light: 0xFFA133, dark: 0xFFA133), Color(light: 0xFDE3C2, dark: 0x4A3417), Color(light: 0xC26A0A, dark: 0xF0A33C))
        }
    }
}

extension Jira {
    static func priority(_ name: String?) -> (symbol: String, color: Color)? {
        switch name?.lowercased() {
        case "highest", "blocker", "critical": ("chevron.up.2", Color(light: 0xC9372C, dark: 0xF87168))
        case "high", "major": ("chevron.up", Color(light: 0xC9372C, dark: 0xF87168))
        case "medium": ("equal", Color(light: 0xE56910, dark: 0xFAA53D))
        case "low", "minor": ("chevron.down", Color(light: 0x1D7AFC, dark: 0x579DFF))
        case "lowest", "trivial": ("chevron.down.2", Color(light: 0x1D7AFC, dark: 0x579DFF))
        default: nil
        }
    }
}
