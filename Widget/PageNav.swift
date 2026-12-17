import SwiftUI
import AppIntents

/// Header navigation: previous / next page buttons around a "1/3" counter.
/// Widgets can't scroll, so these buttons page through the list.
struct PageNav: View {
    let key: String
    let page: Int
    let pages: Int
    let tint: Color
    let fill: Color

    var body: some View {
        HStack(spacing: 5) {
            button("chevron.left", delta: -1, enabled: page > 0)
            Text("\(page + 1)/\(pages)")
                .font(.system(size: 10, weight: .semibold).monospacedDigit())
                .foregroundStyle(tint)
            button("chevron.right", delta: 1, enabled: page < pages - 1)
        }
    }

    private func button(_ symbol: String, delta: Int, enabled: Bool) -> some View {
        Button(intent: PageIntent(key: key, delta: delta)) {
            Image(systemName: symbol)
                .font(.system(size: 10, weight: .bold))
                .frame(width: 24, height: 24)
                .background(fill, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(enabled ? tint : tint.opacity(0.35))
    }
}
