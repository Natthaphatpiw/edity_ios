import SwiftUI

/// Something an admin can take down after a report. Only its owner still gets it, with the time it went (docs/MOBILE_API.md 4.21).
protocol Removable { var removedAt: String? { get } }

extension Removable { var removed: Bool { !(removedAt ?? "").isEmpty } }

extension OrderMessage: Removable {}
extension OrderReview: Removable {}
extension JobPost: Removable {}
extension ServiceCard: Removable {}
extension CreatorService: Removable {}

extension [OrderReview] {
    /// the ones that count: what was taken down is in no average
    var standing: [OrderReview] { filter { !$0.removed } }
}

/// the line beside it, in the same words as the website and the other phone
struct RemovedNote: View {
    let what: RemovableTarget
    init(_ what: RemovableTarget) { self.what = what }
    var body: some View { Note(Labels.removedNotes[what], .bad) }
}

/// the same in a word, where a line does not fit
struct RemovedTag: View {
    static let text = "ทีม Edity นำออกแล้ว"
    var body: some View { Tag(Self.text, .bad) }
}
