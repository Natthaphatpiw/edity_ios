import SwiftUI

extension View {
    /// For the content of a local `.sheet`: messages show over it, and running out of credits opens the top-up on top, so nothing typed is lost.
    ///
    ///     .sheet(isPresented: $open) { OfferSheet().inSheet(topUp: $noCredits) }
    func inSheet(topUp: Binding<Bool> = .constant(false)) -> some View {
        overlay(alignment: .top) { ToastView() }.sheet(isPresented: topUp) { TopUpSheet().overlay(alignment: .top) { ToastView() } }
    }
}

/// Runs an AI call inside a sheet. No credits left flips `topUp` instead of asking the router, which cannot show a sheet over a sheet.
@MainActor func withCredits(_ topUp: Binding<Bool>, _ work: () async throws -> Void) async throws {
    do { try await work() } catch where error.api?.outOfCredits == true { topUp.wrappedValue = true }
}
