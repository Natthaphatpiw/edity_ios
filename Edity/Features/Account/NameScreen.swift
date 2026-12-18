import PhotosUI
import SwiftUI

/// The picture and the name others see. The picture goes on the account as a small square, as on the web.
struct NameScreen: View {
    @State private var name = Session.shared.user?.name ?? ""
    @State private var image = Session.shared.user?.image
    @State private var item: PhotosPickerItem?
    @State private var changing = false
    private var tidy: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    var body: some View {
        Screen("รูปและชื่อที่แสดง") {
            Card {
                Beside(spacing: 16) {
                    Avatar(tidy.isEmpty ? (Session.shared.user?.name ?? "") : tidy, image: image, size: 72)
                    VStack(alignment: .leading, spacing: 8) {
                        PhotosPicker(selection: $item, matching: .images) { Text(changing ? "กำลังเปลี่ยนรูป" : "เปลี่ยนรูป") }
                            .buttonStyle(.lineSmall).disabled(changing)
                        if image?.isEmpty == false {
                            ActionButton("ลบรูป", busy: "กำลังลบ", style: .lineSmall) { await set(nil) }.disabled(changing)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            Card { TextInput("ชื่อที่แสดง", text: $name, limit: 60).textContentType(.name) }
        } bottom: {
            ActionButton("บันทึกชื่อ", busy: "กำลังบันทึก") {
                try await AuthClient.update(name: tidy)
                await Session.shared.refresh()
                Toast.show("บันทึกโปรไฟล์แล้ว")
                Router.shared.back()
            }
            .disabled(tidy.isEmpty || tidy == Session.shared.user?.name)
        }
        .onChange(of: item) { _, picked in
            guard let picked else { return }
            item = nil
            Task {
                changing = true
                defer { changing = false }
                guard let data = try? await picked.loadTransferable(type: Data.self), let photo = UIImage(data: data), let url = Self.square(photo) else {
                    Toast.show("อ่านรูปที่เลือกไม่ได้ ลองรูปอื่น", .bad)
                    return
                }
                await set(url)
            }
        }
    }

    private func set(_ url: String?) async {
        changing = true
        defer { changing = false }
        do {
            try await AuthClient.update(image: url.map(JSONValue.string) ?? .null)
            await Session.shared.refresh()
            image = url
            Toast.show(url == nil ? "ลบรูปโปรไฟล์แล้ว" : "เปลี่ยนรูปโปรไฟล์แล้ว")
        } catch { Problem.show(error) }
    }

    /// the middle of the picture, 256 px square, as a JPEG address
    static func square(_ photo: UIImage) -> String? {
        let side: CGFloat = 256
        let s = photo.size, scale = side / max(1, min(s.width, s.height))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let out = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { _ in
            photo.draw(in: CGRect(x: (side - s.width * scale) / 2, y: (side - s.height * scale) / 2, width: s.width * scale, height: s.height * scale))
        }
        return out.jpegData(compressionQuality: 0.82).map { "data:image/jpeg;base64,\($0.base64EncodedString())" }
    }
}
