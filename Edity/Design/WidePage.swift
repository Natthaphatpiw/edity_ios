import SwiftUI

// A page that uses the room of a wide window: `Screen("…", wide: true)` or `TabScreen("…", wide: true)`. Its lists stand in columns,
// and what is read or filled in on it keeps the reading column. In a narrow window none of this changes anything.

extension EnvironmentValues {
    /// true on such a page while the window is wide; not in a sheet over it
    @Entry var widePage = false
    /// the top bar has its ground at rest too, because the bar of the room beside it always has
    @Entry var barStands = false
}

extension View {
    /// a part of a wide page that keeps the reading column, in the middle of it: the switch at the top, a form, a feed of posts
    func reading() -> some View { frame(maxWidth: Metrics.column, alignment: .leading).frame(maxWidth: .infinity) }
    /// The part of a card that takes what its row is higher than the card itself. Its words keep their own height first: offered less,
    /// a price on one line would shrink.
    func fillsRow() -> some View { modifier(FillsRow()) }
}

private struct FillsRow: ViewModifier {
    @Environment(\.widePage) private var wide
    func body(content: Content) -> some View { content.fixedSize(horizontal: false, vertical: wide).frame(maxHeight: wide ? .infinity : nil, alignment: .top) }
}

/// The cards of a list: under each other on a phone, side by side on a wide page, as many as fit at the reader's text size.
/// A card with a part that `fillsRow()` is as high as its row, so the edges of a row line up.
struct CardGrid<Content: View>: View {
    @ViewBuilder var content: Content
    @Environment(\.widePage) private var wide
    @ScaledMetric(relativeTo: .body) private var grown: CGFloat = 300
    var body: some View {
        LazyVGrid(columns: [wide ? GridItem(.adaptive(minimum: max(300, grown)), spacing: Metrics.gap, alignment: .top) : GridItem(.flexible(), alignment: .top)], alignment: .leading, spacing: Metrics.gap) { content }
            .scrollTargetLayout()
    }
}

/// The card at the top of the page stays there when a window is pulled wider or narrower and one column becomes three.
/// It knows the cards of `CardGrid`, `TileGrid` and every stack marked with `scrollTargetLayout`.
struct KeepsPlace: ViewModifier {
    /// Where the person stopped. Not observed: it is written while the page moves.
    @MainActor private final class Spot {
        var id: String?
        var moved = false
        private var next: Task<Void, Never>?
        private var deaf = Date.distantPast
        /// the cards also move when the window changes; only where they rest afterwards counts
        func see(_ now: String?) {
            next?.cancel()
            guard Date.now > deaf else { return }
            next = Task { try? await Task.sleep(for: .seconds(0.25)); if !Task.isCancelled { id = now } }
        }
        func windowMoves() { next?.cancel() }
        func crossed() { next?.cancel(); deaf = .now + 0.6 }
    }
    @State private var spot = Spot()
    @State private var router = Router.shared
    func body(content: Content) -> some View {
        ScrollViewReader { to in
            content
                .onScrollTargetVisibilityChange(idType: String.self, threshold: 0.5) { spot.see($0.first) }
                .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 6 } action: { _, now in spot.moved = now }
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { _ in spot.windowMoves() }
                .onChange(of: [router.wide, router.paired]) { if spot.moved, let id = spot.id { to.scrollTo(id, anchor: .top) }; spot.crossed() }
        }
    }
}
