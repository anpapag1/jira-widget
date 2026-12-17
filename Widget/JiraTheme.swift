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
    static let blue = Color(light: 0x0C66E4, dark: 0x579DFF)
    static let surface = Color(light: 0xFFFFFF, dark: 0x1D2125)
    static let card = Color(light: 0xF7F8F9, dark: 0x22272B)
    static let text = Color(light: 0x172B4D, dark: 0xB6C2CF)
    static let subtle = Color(light: 0x626F86, dark: 0x8C9BAB)
    static let overdue = Color(light: 0xC9372C, dark: 0xF87168)

    /// Status lozenge colors by Jira status category key: new / indeterminate / done.
    static func lozenge(_ category: String) -> (bg: Color, fg: Color) {
        switch category {
        case "done": (Color(light: 0xBAF3DB, dark: 0x1C3329), Color(light: 0x216E4E, dark: 0x7EE2B8))
        case "indeterminate": (Color(light: 0xCFE1FD, dark: 0x1C2B41), Color(light: 0x0055CC, dark: 0x85B8FF))
        default: (Color(light: 0xDCDFE4, dark: 0x2C333A), Color(light: 0x44546F, dark: 0xB6C2CF))
        }
    }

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
