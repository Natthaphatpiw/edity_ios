import SwiftUI

/// The order on one page: what was agreed, what was paid and when each step was reached. The website prints its page for this.
@MainActor enum OrderPaper {
    static func make(_ d: OrderRoom) -> URL? { PaperFile.make("edity-order-\(d.order.id.suffix(6).uppercased()).pdf") { OrderPaperPage(d: d) } }
}

/// One long page of A4 width as a PDF, in the app's own type.
@MainActor enum PaperFile {
    static func make(_ name: String, @ViewBuilder _ page: () -> some View) -> URL? {
        let width: CGFloat = 595
        let r = ImageRenderer(content: page().padding(32).frame(width: width, alignment: .leading).background(.white).environment(\.dynamicTypeSize, .large))
        r.proposedSize = ProposedViewSize(width: width, height: nil)
        let file = URL.temporaryDirectory.appending(path: name)
        var made = false
        r.render { size, draw in
            var box = CGRect(origin: .zero, size: size)
            guard let pdf = CGContext(file as CFURL, mediaBox: &box, nil) else { return }
            pdf.beginPDFPage(nil)
            draw(pdf)
            pdf.endPDFPage()
            pdf.closePDF()
            made = true
        }
        return made ? file : nil
    }
}

private struct OrderPaperPage: View {
    let d: OrderRoom
    var body: some View {
        let o = d.order
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("ออเดอร์ \(o.id.suffix(6).uppercased())").font(.app(.small)).foregroundStyle(.ink2)
                Text(o.title).font(.app(.title, .semibold))
                FactLine("แบรนด์ \(o.buyerName)", "ครีเอเตอร์ \(o.creatorName)", o.packageName, "สร้างเมื่อ \(Fmt.thai(o.createdAt))")
            }
            Hairline()
            OrderMoneyLines(d: d)
            Hairline()
            OrderPath(o: o)
            if o.termsOpen { Hairline(); Text("ข้อตกลงของงานนี้").font(.app(.body, .semibold)); Text(o.termsText ?? "").font(.app(.small)) }
        }
        .foregroundStyle(.ink)
    }
}
