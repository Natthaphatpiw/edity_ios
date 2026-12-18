import Photos
import SwiftUI

/// The QR with its amount and the time it stays good, saving it for the bank app on this same phone, and the slip.
struct PromptPay: View {
    let pay: Checkout
    let payment: PaymentOrder
    let taxInvoice: Bool
    let renew: () -> Void
    @State private var picking = false
    @State private var saved = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { clock in content(late: late(clock.date), now: clock.date) }
            .mediaPicker($picking, kinds: [.image]) { files in if let f = files.first { Task { await pay.send(slip: f) } } }
    }

    private func late(_ now: Date) -> Bool { payment.qrPayload.isEmpty || (Fmt.date(payment.expiresAt).map { $0 <= now } ?? false) }

    @ViewBuilder private func content(late: Bool, now: Date) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .lastTextBaseline) {
                Text(Fmt.baht(payment.amountThb)).oneLine().font(.app(.title, .semibold)).monospacedDigit().foregroundStyle(.ink)
                Spacer()
                if !late, let end = Fmt.date(payment.expiresAt) { Text("ใช้ได้อีก \(Fmt.clock(end.timeIntervalSince(now)))").font(.app(.small, .medium)).monospacedDigit().foregroundStyle(.ink2) }
            }
            if payment.status == .rejected { Note("สลิปก่อนหน้านี้ใช้ไม่ได้" + (payment.note.map { $0.isEmpty ? "" : ": \($0)" } ?? ""), .bad) }
            if late { lateNote } else { code }
            if let t = pay.trouble { Note(t, .bad) }
            if pay.sending { HStack(spacing: 10) { ProgressView(); Text("กำลังตรวจสลิป").font(.app(.body, .medium)) }.foregroundStyle(.ink).frame(maxWidth: .infinity, minHeight: 56) } else { buttons(late) }
            Text((payment.mode == .auto ? "ตรวจกับธนาคารอัตโนมัติ ได้รับทันทีที่สลิปถูกต้อง" : "ทีมงานตรวจสลิปก่อน แล้วระบบเพิ่มให้เอง") + " จ่ายครั้งเดียว ไม่ตัดเงินอัตโนมัติ" + (taxInvoice ? " ขอใบกำกับภาษีได้หลังชำระเงิน" : "")).font(.app(.small)).foregroundStyle(.ink2)
        }
    }

    private var code: some View {
        VStack(alignment: .leading, spacing: 14) {
            QRPicture(payment.qrPayload).frame(maxWidth: 220).padding(14).overlay(RoundedRectangle(cornerRadius: Metrics.innerRadius, style: .continuous).strokeBorder(.n200, lineWidth: 1.5)).frame(maxWidth: .infinity)
                .accessibilityLabel("คิวอาร์พร้อมเพย์ \(Fmt.baht(payment.amountThb))")
            VStack(alignment: .leading, spacing: 8) {
                step(1, Text("บันทึกรูป QR แล้วเปิดในแอปธนาคาร ยอดเงินขึ้นให้เอง"))
                step(2, Text("เช็กชื่อผู้รับให้ตรงกับ ") + Text(payment.accountName).font(.app(.small, .semibold)))
                step(3, Text("กลับมาแนบสลิปที่นี่"))
            }
        }
    }

    private func step(_ n: Int, _ text: Text) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) { Text("\(n)").font(.app(.small, .semibold)).monospacedDigit(); text.font(.app(.small)).frame(maxWidth: .infinity, alignment: .leading) }.foregroundStyle(.ink)
    }

    private var lateNote: some View {
        Note(payment.status == .rejected ? "แนบสลิปใบใหม่ หรือสร้าง QR ใหม่ถ้ายังไม่ได้โอน" : "QR หมดเวลาแล้ว ถ้าโอนไปแล้วแนบสลิปได้เลย ถ้ายังไม่โอนให้สร้าง QR ใหม่", .warn)
    }

    @ViewBuilder private func buttons(_ late: Bool) -> some View {
        let slip = Button("แนบสลิป") { picking = true }
        if late {
            slip.buttonStyle(.inkLarge)
            Button("สร้าง QR ใหม่", action: renew).buttonStyle(.lineLarge).disabled(pay.opening)
        } else if saved {
            slip.buttonStyle(.inkLarge)
            ActionButton("บันทึกรูป QR อีกครั้ง", busy: "กำลังบันทึก", style: .lineLarge) { try await save() }
        } else {
            ActionButton("บันทึกรูป QR", busy: "กำลังบันทึก") { try await save() }
            slip.buttonStyle(.lineLarge)
        }
    }

    private func save() async throws {
        guard let card = card() else { return }
        guard await PHPhotoLibrary.requestAuthorization(for: .addOnly) != .denied else { Toast.show("เปิดสิทธิ์รูปภาพให้ Edity ในการตั้งค่าของ iPhone ก่อน", .bad); return }
        do {
            try await PHPhotoLibrary.shared().performChanges { PHAssetChangeRequest.creationRequestForAsset(from: card) }
            withAnimation(.move) { saved = true }
            Toast.show("บันทึกรูป QR ลงคลังภาพแล้ว")
        } catch { Toast.show("บันทึกรูปไม่สำเร็จ ลองใหม่อีกครั้ง", .bad) }
    }

    /// the QR with the amount and the receiver under it, for the bank app to read from the photo library
    private func card() -> UIImage? {
        guard let qr = QRPicture.image(payment.qrPayload) else { return nil }
        let edge: CGFloat = 60, size = CGSize(width: qr.size.width + edge * 2, height: qr.size.height + edge * 2 + 110)
        let f = UIGraphicsImageRendererFormat(); f.scale = 1; f.opaque = true
        return UIGraphicsImageRenderer(size: size, format: f).image { c in
            UIColor.white.setFill(); c.fill(CGRect(origin: .zero, size: size))
            c.cgContext.interpolationQuality = .none
            qr.draw(in: CGRect(x: edge, y: edge, width: qr.size.width, height: qr.size.height))
            let middle = NSMutableParagraphStyle(); middle.alignment = .center
            func line(_ s: String, _ y: CGFloat, _ points: CGFloat, _ name: String) { (s as NSString).draw(in: CGRect(x: 0, y: y, width: size.width, height: points * 1.6), withAttributes: [.font: UIFont(name: name, size: points) ?? .systemFont(ofSize: points), .foregroundColor: UIColor.black, .paragraphStyle: middle]) }
            line(Fmt.baht(payment.amountThb), qr.size.height + edge + 20, 40, "NotoSansThai-SemiBold")
            line(payment.accountName, qr.size.height + edge + 82, 28, "NotoSansThai-Regular")
        }
    }
}
