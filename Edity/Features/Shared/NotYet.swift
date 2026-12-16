import SwiftUI

/// Stands in for a screen that is still being built. None may be left in a release.
struct NotYet: View {
    let title: String
    let icon: DuoIcon
    var closes = false
    init(_ title: String, _ icon: DuoIcon, closes: Bool = false) { self.title = title; self.icon = icon; self.closes = closes }
    var body: some View { Screen(title, closes: closes) { EmptyNote(icon, "กำลังทำหน้านี้") } }
}
