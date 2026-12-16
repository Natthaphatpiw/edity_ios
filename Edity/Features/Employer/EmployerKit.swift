import SwiftUI

/// what a shop sells: the market's categories without the two that are kinds of work
let productCategories = LabelMap(Labels.marketCategories.items.filter { $0.id != "ugc" && $0.id != "live" }.map { ($0.id, $0.label) })

/// closes a sheet and goes on once it is gone: the app cannot open a second one, or push under it, before that
@MainActor func afterClosing(_ close: () -> Void, _ next: @escaping @MainActor () -> Void) {
    close()
    Task { try? await Task.sleep(for: .milliseconds(400)); next() }
}

extension Router {
    /// puts another screen in the place of the one on top, so "back" skips a form that is done
    func replace(_ route: Route) {
        var p = paths[place] ?? []
        if !p.isEmpty { p.removeLast() }
        paths[place] = p + [route]
    }
}
