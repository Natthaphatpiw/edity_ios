import SwiftUI

/// The rows with the playhead standing in the middle.
struct TimelineBox: View {
    let model: EditorModel
    let state: TimelineState
    let film: Filmstrips

    var body: some View {
        ZStack(alignment: .topLeading) {
            TimelineCanvas(model: model, state: state, film: film)
            TimelineTouch(model: model, state: state)
            Capsule().fill(.ink).frame(width: 2).overlay(alignment: .top) { RoundedRectangle(cornerRadius: 3.5, style: .continuous).fill(.ink).frame(width: 10, height: 13) }
                .padding(.top, 20).padding(.bottom, 2).frame(maxWidth: .infinity).allowsHitTesting(false).accessibilityHidden(true)
            RowHeads(model: model, state: state)
        }
        .clipped()
        .onGeometryChange(for: CGSize.self) { $0.size } action: { s in
            state.size = s
            state.scroll(to: state.lift, TimelinePlan(model.project))
            state.showMain(TimelinePlan(model.project))
        }
        .onAppear { film.onNews = { state.film += 1 } }
        .onChange(of: model.selection) { show() }
        .onChange(of: model.project.tracks.count) { state.scroll(to: state.lift, TimelinePlan(model.project)) }
    }

    /// the row of what was just picked comes into view
    private func show() {
        let plan = TimelinePlan(model.project)
        guard state.held == nil, let c = model.clip, let r = plan.row(c.trackId) else { return }
        let room = state.size.height - TimelinePlan.ruler
        if r.y < state.lift { state.scroll(to: r.y - TimelinePlan.gap, plan) } else if r.y + r.height > state.lift + room { state.scroll(to: r.y + r.height + 8 - room, plan) }
    }
}
