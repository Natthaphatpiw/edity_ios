import Observation
import SwiftUI

/// How far the rows are scrolled and what a finger is doing on the timeline. The playhead stays in the middle: time is the sideways scroll.
@MainActor @Observable
final class TimelineState {
    var size = CGSize.zero
    var lift: CGFloat = 0
    /// where a dragged edge snapped to
    var guide: Double?
    /// the clip that hangs on the finger
    var held: String?
    /// goes up when a picture for the filmstrip or a sound's shape has arrived
    var film = 0

    var mid: CGFloat { size.width / 2 }

    func scroll(to y: CGFloat, _ plan: TimelinePlan) { lift = y.clamped(0...max(0, plan.height + 8 - (size.height - TimelinePlan.ruler))) }

    /// the main row in sight
    func showMain(_ plan: TimelinePlan) {
        guard let main = plan.main, size.height > 0 else { return }
        let room = size.height - TimelinePlan.ruler
        if main.y + main.height - lift > room { scroll(to: main.y + main.height + 8 - room, plan) } else if main.y < lift { scroll(to: main.y - TimelinePlan.gap, plan) }
    }
}
