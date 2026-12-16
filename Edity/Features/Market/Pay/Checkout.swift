import Observation
import SwiftUI

/// One payment from the QR to the receipt. The server decides the price, checks the slip and hands over what was bought.
@MainActor @Observable
final class Checkout {
    struct Answer: Decodable { var payment: PaymentOrder; var credits: Double?; var plan: String? }
    private struct Opened: Decodable { let payment: PaymentOrder }

    private(set) var payment: PaymentOrder?
    private(set) var opening = false
    private(set) var sending = false
    var trouble: String?
    private var said = false

    func open(_ kind: PaymentKind, _ itemId: String) async {
        guard !opening else { return }
        opening = true; trouble = nil
        defer { opening = false }
        do {
            let r: Opened = try await API.send("POST", "/v1/payments/checkout", ["kind": kind.rawValue, "itemId": itemId])
            take(r.payment)
        } catch { trouble = error.thai }
    }

    func send(slip file: MediaFile) async {
        guard let p = payment, !sending else { return }
        sending = true; trouble = nil
        defer { sending = false; try? FileManager.default.removeItem(at: file.url) }
        do {
            // the server reads JPEG, PNG and WebP up to 4 MB; a phone's HEIC is turned into a JPEG
            guard let d = await file.frame(at: 0, side: 2000)?.jpegData(compressionQuality: 0.85) else { throw APIError(status: 400, message: "เปิดรูปสลิปไม่ได้ ลองแนบใหม่") }
            let url = try await Upload.data(d, as: .doc, name: "slip.jpg", type: "image/jpeg").url
            let r: Answer = try await API.send("POST", "/v1/payments/\(p.id)/slip", ["slipUrl": url], timeout: 60)
            take(r.payment)
        } catch { trouble = error.thai; Haptic.failed() }
    }

    func pretend() async {
        guard let p = payment, !sending else { return }
        sending = true; trouble = nil
        defer { sending = false }
        do { let r: Answer = try await API.send("POST", "/v1/payments/\(p.id)/test", [String: String]()); take(r.payment) } catch { trouble = error.thai }
    }

    /// asks every 8 seconds while a person checks the slip and the sheet stays open
    func watch() async {
        while !Task.isCancelled, let p = payment, p.status == .review {
            try? await Task.sleep(for: .seconds(8))
            guard !Task.isCancelled else { return }
            if let r: Answer = try? await API.get("/v1/payments/\(p.id)") { take(r.payment) }
        }
    }

    private func take(_ p: PaymentOrder) {
        withAnimation(.move) { payment = p }
        guard p.status == .paid, !said else { return }
        said = true
        Haptic.done()
        Task {
            await Session.shared.refresh()
            Paid.shared.say(p)
            await Waiting.shared.load(force: true)
        }
    }
}
