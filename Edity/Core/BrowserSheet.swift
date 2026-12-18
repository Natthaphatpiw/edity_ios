import AuthenticationServices
import UIKit

/// The system's own browser for signing in somewhere else. It comes back with the address that was called at the end;
/// closing it throws `CancellationError`.
@MainActor
final class BrowserSheet: NSObject, ASWebAuthenticationPresentationContextProviding {
    private var session: ASWebAuthenticationSession?

    func open(_ url: URL, scheme: String) async throws -> URL {
        try await withCheckedThrowingContinuation { done in
            let s = ASWebAuthenticationSession(url: url, callback: .customScheme(scheme)) { back, error in
                if let back { done.resume(returning: back) } else { done.resume(throwing: (error as? ASWebAuthenticationSessionError)?.code == .canceledLogin ? CancellationError() : error ?? CancellationError()) }
            }
            s.presentationContextProvider = self
            session = s
            if !s.start() { session = nil; done.resume(throwing: APIError(status: 400, message: "เปิดเบราว์เซอร์ไม่ได้ ลองอีกครั้ง")) }
        }
    }

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor { UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first ?? ASPresentationAnchor() }
}
