import SwiftUI
import AppKit
import WidgetKit

/// The Jira logo, from the bundled vector-rendered asset (the artwork carries its own margin).
struct JiraMark: View {
    var body: some View {
        Image("JiraLogo")
            .resizable()
            .scaledToFit()
            .scaleEffect(1.33)
    }
}

struct Sparkline: View {
    let values: [Int]
    var color: Color = Jira.blue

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
                    .fill(LinearGradient(colors: [color.opacity(0.28), color.opacity(0)],
                                         startPoint: .top, endPoint: .bottom))
                    Path { p in p.move(to: pts[0]); pts.dropFirst().forEach { p.addLine(to: $0) } }
                        .stroke(color, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                }
                if let last = pts.last {
                    Circle().fill(color).frame(width: 8, height: 8).position(last)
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

extension WidgetFamily {
    /// Extra large portrait only exists from macOS 27.
    var isExtraLargePortrait: Bool {
        if #available(macOS 27, *) { return self == .systemExtraLargePortrait }
        return false
    }

    /// Large, extra large and extra large portrait get the roomy layout.
    var isRoomy: Bool { self == .systemLarge || self == .systemExtraLarge || isExtraLargePortrait }
}

/// One place for how many tickets each family shows per page.
func rowLimit(for family: WidgetFamily) -> Int {
    if family.isExtraLargePortrait { return 13 }
    switch family {
    case .systemSmall: return 1
    case .systemMedium: return 3
    case .systemExtraLarge: return 12   // two columns of 6
    default: return 6
    }
}

/// Every size both widgets offer.
func supportedWidgetFamilies() -> [WidgetFamily] {
    var f: [WidgetFamily] = [.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge]
    if #available(macOS 27, *) { f.append(.systemExtraLargePortrait) }
    return f
}

/// Lets tools/snapshots render a widget at a chosen size outside WidgetKit (widgetFamily is read-only).
private struct FamilyOverrideKey: EnvironmentKey { static let defaultValue: WidgetFamily? = nil }
extension EnvironmentValues {
    var familyOverride: WidgetFamily? {
        get { self[FamilyOverrideKey.self] }
        set { self[FamilyOverrideKey.self] = newValue }
    }
}
