import Photos
import SwiftUI

/// Where the page lives: copy it, send it, open it, show its QR.
struct KitLinkCard: View {
    let handle: String
    /// only its owner can open the page while the profile is a draft
    let draft: Bool
    @State private var qr = false
    private var address: URL { siteLink("/m/\(handle)") }

    var body: some View {
        Card(.sky) {
            CardHead("ลิงก์ของคุณ", sub: "แปะไว้ในโปรไฟล์ TikTok หรือส่งให้แบรนด์ได้ทันที")
            Copier(address.absoluteString) { done in
                HStack(spacing: 10) {
                    Text(address.absoluteString.replacing("https://", with: "")).font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(1).truncationMode(.middle).frame(maxWidth: .infinity, alignment: .leading)
                    if done { Text("คัดลอกแล้ว").font(.app(.small, .medium)).foregroundStyle(.good).fixedSize() }
                    Image(systemName: done ? "checkmark" : "doc.on.doc").font(.system(size: 15, weight: .semibold)).foregroundStyle(done ? .good : .ink2)
                }
                .fieldBox(face: true)
            }
            .buttonStyle(Press()).accessibilityLabel("คัดลอกลิงก์ \(address.absoluteString)")
            Flow(spacing: 8) {
                ShareLink(item: address) { Text("ส่งลิงก์") }.buttonStyle(.ink)
                Button("เปิดหน้าจริง") { Router.shared.go(.mediaKit(handle: handle)) }.buttonStyle(.line)
                Button("QR") { qr = true }.buttonStyle(.line).accessibilityLabel("แสดง QR ของลิงก์")
            }
            if draft {
                Note("ตอนนี้มีแค่คุณที่เปิดลิงก์นี้ได้ เปิดโปรไฟล์ก่อน แล้วคนอื่นจะเห็น", .warn)
                TextLink("ไปเปิดโปรไฟล์") { Router.shared.go(.hubProfile) }
            }
        }
        .sheet(isPresented: $qr) { LinkQRPanel(address: address).inSheet() }
    }
}

/// the link as a QR, to show at a meeting or put in a slide
private struct LinkQRPanel: View {
    let address: URL
    var body: some View {
        Panel("QR ของมีเดียคิท", address.absoluteString.replacing("https://", with: "")) {
            QRPicture(address.absoluteString).frame(maxWidth: 260).frame(maxWidth: .infinity).accessibilityLabel("QR ไปที่ \(address.absoluteString)")
            ActionButton("บันทึกรูป QR", busy: "กำลังบันทึก") { try await save() }
        }
    }

    private func save() async throws {
        guard let code = QRPicture.image(address.absoluteString, side: 960), let file = onPaper(code).pngData() else { throw Self.failed }
        guard await PHPhotoLibrary.requestAuthorization(for: .addOnly) != .denied else { throw APIError(status: 403, message: "เปิดสิทธิ์รูปภาพให้ Edity ในการตั้งค่าของ iPhone ก่อน") }
        do { try await PHPhotoLibrary.shared().performChanges { PHAssetCreationRequest.forAsset().addResource(with: .photo, data: file, options: nil) } } catch { throw Self.failed }
        Haptic.done()
        Toast.show("บันทึกรูป QR ลงคลังภาพแล้ว")
    }
    private static let failed = APIError(status: 0, message: "บันทึกรูปไม่สำเร็จ ลองใหม่อีกครั้ง")

    /// scanners need a white edge of four cells around the code
    private func onPaper(_ code: UIImage) -> UIImage {
        let edge = code.size.width * 0.14, side = code.size.width + edge * 2
        let f = UIGraphicsImageRendererFormat.default()
        f.scale = 1; f.opaque = true
        return UIGraphicsImageRenderer(size: .init(width: side, height: side), format: f).image { c in UIColor.white.setFill(); c.fill(.init(x: 0, y: 0, width: side, height: side)); code.draw(at: .init(x: edge, y: edge)) }
    }
}
