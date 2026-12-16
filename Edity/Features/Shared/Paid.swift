import Observation
import SwiftUI

/// What was paid for last. The checkout sheet says it once the money is in; a screen that waits for it listens with `onPaid`.
///
///     .onPaid(.order, id) { await room.load() }
@MainActor @Observable
final class Paid {
    static let shared = Paid()
    private(set) var last: PaymentOrder?
    private(set) var times = 0
    func say(_ p: PaymentOrder) { last = p; times += 1 }
}

extension View {
    /// runs after a payment of this kind went through; `itemId` nil takes any item of the kind
    func onPaid(_ kind: PaymentKind, _ itemId: String? = nil, then: @escaping @MainActor () async -> Void) -> some View {
        onChange(of: Paid.shared.times) { _, _ in
            guard let p = Paid.shared.last, p.kind == kind, itemId == nil || p.itemId == itemId else { return }
            Task { await then() }
        }
    }
}
