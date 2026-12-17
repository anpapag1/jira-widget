import SwiftUI
import AppIntents

/// A scroll-bar look-alike: up arrow, track with a thumb showing the position, down arrow.
/// Widgets can't scroll, so the arrows page through the list.
struct PagerBar: View {
    let key: String
    let page: Int
    let pages: Int
    let tint: Color
    let track: Color

    var body: some View {
        VStack(spacing: 3) {
            Button(intent: PageIntent(key: key, delta: -1)) {
                Image(systemName: "chevron.up").font(.system(size: 8, weight: .bold))
                    .frame(width: 14, height: 14)
            }
            .buttonStyle(.plain).foregroundStyle(page > 0 ? tint : tint.opacity(0.3))

            GeometryReader { g in
                let thumb = max(16, g.size.height / CGFloat(pages))
                let travel = g.size.height - thumb
                ZStack(alignment: .top) {
                    Capsule().fill(track).frame(width: 4)
                    Capsule().fill(tint).frame(width: 4, height: thumb)
                        .offset(y: pages > 1 ? travel * CGFloat(page) / CGFloat(pages - 1) : 0)
                }
                .frame(maxWidth: .infinity)
            }

            Button(intent: PageIntent(key: key, delta: 1)) {
                Image(systemName: "chevron.down").font(.system(size: 8, weight: .bold))
                    .frame(width: 14, height: 14)
            }
            .buttonStyle(.plain).foregroundStyle(page < pages - 1 ? tint : tint.opacity(0.3))
        }
        .frame(width: 14)
    }
}
