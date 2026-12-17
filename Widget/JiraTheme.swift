import SwiftUI
import AppKit
import WidgetKit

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

/// A Jira-style mark: three stacked rounded diamonds in blue shades.
struct JiraMark: View {
    var body: some View {
        GeometryReader { g in
            let w = min(g.size.width, g.size.height)
            let d = w * 0.5
            ZStack {
                diamond(d).fill(Color(light: 0x0052CC, dark: 0x2F7BF5)).offset(x: -w * 0.16, y: w * 0.2)
                diamond(d).fill(Color(light: 0x2684FF, dark: 0x4C9AFF)).offset(x: 0, y: w * 0.02)
                diamond(d).fill(Color(light: 0x6AAEFF, dark: 0x85B8FF)).offset(x: w * 0.16, y: -w * 0.16)
            }
            .frame(width: g.size.width, height: g.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func diamond(_ d: CGFloat) -> some Shape {
        RoundedRectangle(cornerRadius: d * 0.22).rotation(.degrees(45)).size(width: d, height: d)
    }
}

struct Sparkline: View {
    let values: [Int]

    var body: some View {
        GeometryReader { g in
            let pts = points(in: g.size)
            ZStack {
                if pts.count > 1 {
                    Path { p in
                        p.move(to: CGPoint(x: pts[0].x, y: g.size.height))
                        pts.forEach { p.addLine(to: $0) }
                        p.addLine(to: CGPoint(x: pts.last!.x, y: g.size.height))
                        p.closeSubpath()
                    }
                    .fill(LinearGradient(colors: [Jira.blue.opacity(0.28), Jira.blue.opacity(0)],
                                         startPoint: .top, endPoint: .bottom))
                    Path { p in p.move(to: pts[0]); pts.dropFirst().forEach { p.addLine(to: $0) } }
                        .stroke(Jira.blue, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                }
                if let last = pts.last {
                    Circle().fill(Jira.blue).frame(width: 8, height: 8).position(last)
                }
            }
        }
    }

    private func points(in size: CGSize) -> [CGPoint] {
        guard !values.isEmpty else { return [] }
        let lo = Double(values.min()!), hi = Double(values.max()!)
        let pad: CGFloat = 6
        let n = values.count
        return values.enumerated().map { i, v in
            let x = n == 1 ? size.width - pad : pad + CGFloat(i) / CGFloat(n - 1) * (size.width - 2 * pad)
            let y = hi == lo ? size.height * 0.45
                : size.height - pad - CGFloat((Double(v) - lo) / (hi - lo)) * (size.height - 2 * pad)
            return CGPoint(x: x, y: y)
        }
    }
}

/// One place for how many rows each family fetches and shows.
func rowLimit(for family: WidgetFamily) -> Int {
    switch family {
    case .systemSmall: 1
    case .systemMedium: 3
    default: 5
    }
}
