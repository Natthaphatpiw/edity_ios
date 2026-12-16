import CoreImage.CIFilterBuiltins
import SwiftUI

/// Something ready to be handed to the system's share sheet: a file made on the device, a link.
struct ShareThing: Identifiable { let id = UUID(); let items: [Any]; init(_ items: Any...) { self.items = items } }

extension View {
    /// the system share sheet for something made just now; for a link that is already there use `ShareLink`
    func shares(_ thing: Binding<ShareThing?>) -> some View { sheet(item: thing) { ActivityView(items: $0.items).presentationDetents([.medium, .large]).ignoresSafeArea() } }
}

private struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController { UIActivityViewController(activityItems: items, applicationActivities: nil) }
    func updateUIViewController(_ c: UIActivityViewController, context: Context) {}
}

/// puts words on the clipboard and says so
@MainActor func copy(_ text: String, _ said: String = "คัดลอกลิงก์แล้ว") { UIPasteboard.general.string = text; Toast.show(said) }

/// the public address of a page of the website
func siteLink(_ path: String) -> URL { URL(string: path, relativeTo: Hosts.site)!.absoluteURL }

/// A QR code drawn sharp at any size.
struct QRPicture: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        if let image = Self.image(text) { Image(uiImage: image).interpolation(.none).resizable().scaledToFit().accessibilityLabel("คิวอาร์โค้ด") }
    }
    static func image(_ text: String, side: CGFloat = 720) -> UIImage? {
        let f = CIFilter.qrCodeGenerator()
        f.message = Data(text.utf8)
        f.correctionLevel = "M"
        guard let small = f.outputImage else { return nil }
        let k = (side / small.extent.width).rounded(.down)
        let big = small.transformed(by: .init(scaleX: k, y: k))
        return CIContext().createCGImage(big, from: big.extent).map { UIImage(cgImage: $0) }
    }
}
