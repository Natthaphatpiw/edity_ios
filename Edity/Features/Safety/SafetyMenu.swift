import SwiftUI

/// "รายงาน" and "บล็อก" on a person, a job, a service or a chat: one menu, the same two lines everywhere.
struct SafetyMenu: View {
    enum Look { case bar, plain }
    let what: Reportable
    /// the line of the menu, "รายงานบริการนี้"
    let label: String
    /// nil where there is nobody to block (a sample profile)
    var person: OtherPerson?
    /// `.bar` for the round button of a screen's top bar, `.plain` for the dots inside a card
    var look = Look.bar
    /// "แชร์" as the first line, where the bar has no room for a button of its own
    var page: PageLink?
    /// after a block the page may no longer be theirs to see
    var onBlocked: () async -> Void = {}
    @State private var open: SafetyAsk?

    var body: some View {
        Menu {
            if let page { page.link { Label("แชร์", systemImage: "square.and.arrow.up") } }
            Button(label, systemImage: "flag") { Router.shared.needAccount { open = .report } }
            if let person { Button("บล็อก \(person.name)", systemImage: "nosign") { Router.shared.needAccount { open = .block } } }
        } label: {
            switch look {
            case .bar: RoundFace(symbol: "ellipsis")
            case .plain: MoreDots()
            }
        }
        .accessibilityLabel("ตัวเลือกเพิ่มเติม")
        .modifier(SafetySheets(open: $open, what: what, person: person, onBlocked: onBlocked))
    }
}

/// The small flag beside one thing in a list: a message, a review.
struct ReportFlag: View {
    let what: Reportable
    let label: String
    var person: OtherPerson?
    var onBlocked: () async -> Void = {}
    @State private var open: SafetyAsk?

    var body: some View {
        Button { Router.shared.needAccount { open = .report } } label: {
            Image(systemName: "flag").font(.system(size: 14, weight: .medium)).foregroundStyle(.ink2).frame(width: Metrics.touch, height: Metrics.touch).contentShape(.rect)
        }
        .buttonStyle(Press()).accessibilityLabel(label)
        .modifier(SafetySheets(open: $open, what: what, person: person, onBlocked: onBlocked))
    }
}

enum SafetyAsk: String, Identifiable { case report, block; var id: String { rawValue } }

private struct SafetySheets: ViewModifier {
    @Binding var open: SafetyAsk?
    let what: Reportable
    let person: OtherPerson?
    let onBlocked: () async -> Void
    @State private var end = SafetyEnd()

    func body(content: Content) -> some View {
        content.sheet(item: $open, onDismiss: leave) { ask in
            if ask == .block, let person { BlockSheet(person: person, end: $end) } else { ReportSheet(what: what, person: person, end: $end) }
        }
    }

    /// a screen cannot change while a sheet still lies over it
    private func leave() {
        let e = end
        end = SafetyEnd()
        guard e.blocked || e.list else { return }
        Task {
            if e.blocked { await onBlocked() }
            if e.list { Router.shared.go(.accountBlocked) }
        }
    }
}

/// What happened in a sheet, for the page under it.
struct SafetyEnd: Equatable {
    var blocked = false
    /// "ดูคนที่บล็อกไว้" was pressed
    var list = false
}
