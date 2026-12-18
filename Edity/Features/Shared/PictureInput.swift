import SwiftUI

/// A picture of a form: pick it, see it at once, get its stored address. Pictures only, made smaller before they are sent.
struct PictureInput: View {
    enum Shape { case round, wide, tall }
    let title: String
    @Binding var address: String
    var shape = Shape.wide
    @State private var picking = false
    @State private var local: UIImage?
    @State private var busy = false
    init(_ title: String, address: Binding<String>, shape: Shape = .wide) { self.title = title; _address = address; self.shape = shape }

    private var has: Bool { local != nil || !address.isEmpty }
    private var size: CGSize { switch shape { case .round: .init(width: 88, height: 88); case .wide: .init(width: 148, height: 111); case .tall: .init(width: 90, height: 160) } }

    var body: some View {
        HStack(spacing: 16) {
            Button { picking = true } label: {
                ZStack {
                    if let local { Image(uiImage: local).resizable().scaledToFill() } else if !address.isEmpty { Picture(address) } else { Color.n100; Duo(.image, 28) }
                    if busy { Color.white.opacity(0.7); ProgressView() }
                }
                .frame(width: size.width, height: size.height).clipShape(.rect(cornerRadius: shape == .round ? 44 : Metrics.innerRadius, style: .continuous))
            }
            .buttonStyle(Press()).accessibilityLabel(has ? "เปลี่ยนรูป" : title)
            VStack(alignment: .leading, spacing: 2) {
                TextLink(has ? "เปลี่ยนรูป" : title) { picking = true }
                if has, !busy { Button("เอาออก") { local = nil; address = "" }.font(.app(.small)).foregroundStyle(.ink2).frame(minHeight: Metrics.touch).buttonStyle(Press()) }
            }
            Spacer(minLength: 0)
        }
        .mediaPicker($picking, kinds: [.image]) { files in if let f = files.first { send(f) } }
    }

    private func send(_ f: MediaFile) {
        busy = true
        Task {
            defer { busy = false }
            local = await f.frame(at: 0, side: 600)
            do { address = try await Upload.picture(f, side: shape == .round ? 640 : 1600) } catch { local = nil; Problem.show(error) }
        }
    }
}

extension Upload {
    /// a JPEG no larger than `side` on its long edge, in the account's picture folder
    static func picture(_ file: MediaFile, side: CGFloat = 1600) async throws -> String {
        defer { try? FileManager.default.removeItem(at: file.url) }
        guard let image = await file.frame(at: 0, side: side) else { throw unreadable }
        return try await picture(image, name: file.name)
    }
    static let unreadable = APIError(status: 400, message: "เปิดรูปนี้ไม่ได้ ลองไฟล์อื่น")

    static func picture(_ image: UIImage, name: String) async throws -> String {
        guard let small = onWhite(image).jpegData(compressionQuality: 0.86) else { throw unreadable }
        return try await data(small, as: .image, name: (name as NSString).deletingPathExtension + ".jpg", type: "image/jpeg").url
    }

    /// a logo with a see-through ground must not turn black in a JPEG
    private static func onWhite(_ i: UIImage) -> UIImage {
        let f = UIGraphicsImageRendererFormat.default()
        f.scale = i.scale; f.opaque = true
        return UIGraphicsImageRenderer(size: i.size, format: f).image { c in UIColor.white.setFill(); c.fill(CGRect(origin: .zero, size: i.size)); i.draw(at: .zero) }
    }
}
