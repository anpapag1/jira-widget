import SwiftUI

/// A miniature widget in a theme's colors, used by the Appearance picker in Settings.
struct ThemeTile: View {
    let theme: WidgetTheme
    let selected: Bool
    let action: () -> Void

    private let accent = Color(red: 0.09, green: 0.41, blue: 0.86)

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                preview
                    .aspectRatio(96.0 / 68.0, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(selected ? accent : Color.primary.opacity(0.12), lineWidth: selected ? 3 : 1)
                    }
                Text(theme.label)
                    .font(.caption.weight(selected ? .semibold : .regular))
                    .lineLimit(1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(theme.label)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    private var preview: some View {
        let p = theme.palette
        return GeometryReader { g in
            let k = g.size.width / 96
            ZStack(alignment: .topLeading) {
                Rectangle().fill(p.surface)
                bar(p.text.opacity(0.9), w: 34, h: 6, x: 10, y: 9, k: k)
                ForEach(0..<3, id: \.self) { i in
                    let y = 24 + CGFloat(i) * 14
                    let dots = [p.todo.dot, p.inProgress.dot, p.done.dot]
                    Circle().fill(dots[i]).frame(width: 6 * k, height: 6 * k).offset(x: 10 * k, y: (y + 1) * k)
                    bar(p.text.opacity(0.55), w: 38, h: 5, x: 21, y: y + 1, k: k)
                    bar(p.blue.opacity(0.35), w: 20, h: 8, x: 68, y: y, k: k)
                }
            }
        }
    }

    private func bar(_ color: Color, w: CGFloat, h: CGFloat, x: CGFloat, y: CGFloat, k: CGFloat) -> some View {
        Capsule().fill(color).frame(width: w * k, height: h * k).offset(x: x * k, y: y * k)
    }
}
