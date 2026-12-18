import SwiftUI

/// What people who hired said; `scores` adds the average for each side of the work.
struct ReviewsCard: View {
    let first: Paged<OrderReview>
    var scores: OrderReviewScores?
    @State private var list: Pages<Paged<OrderReview>>
    @State private var all = false
    private let few = 4

    /// `reviews`: the first page, as it came with the profile or the service
    init(creator: String, reviews: Paged<OrderReview>, scores: OrderReviewScores? = nil) {
        first = reviews; self.scores = scores
        _list = State(initialValue: Pages("/v1/market/creators/\(creator)/reviews", first: reviews))
    }

    static let sides: [(String, KeyPath<OrderReviewScores, Double>)] = [("ตอบไว", \.response), ("บริการ", \.service), ("ฝีมือ", \.skill), ("คุ้มราคา", \.value)]

    var body: some View {
        let reviews = list.items
        Card {
            CardHead(list.total > 0 ? "รีวิวล่าสุด \(Fmt.number(Double(list.total)))" : "รีวิวล่าสุด")
            if reviews.isEmpty { Text("ยังไม่มีรีวิว รีวิวมาจากนายจ้างที่จ้างผ่าน Edity และงานจบแล้วเท่านั้น").font(.app(.small)).foregroundStyle(.ink2) }
            else {
                if let scores {
                    VStack(spacing: 0) {
                        ForEach(Self.sides, id: \.0) { name, side in
                            let v = scores[keyPath: side]
                            HStack { Text(name).foregroundStyle(.ink2); Spacer(); Stars(value: v); Text(String(format: "%.1f", v)).fontWeight(.semibold).monospacedDigit().foregroundStyle(.ink) }.font(.app(.small)).padding(.vertical, 6)
                        }
                    }
                    .plate()
                }
                Rows(Array(reviews.prefix(all ? reviews.count : few))) { r in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) { Text(r.buyerName).font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(1); Stars(value: r.rating, size: 12); Spacer(minLength: 8); Text(Fmt.thai(r.at)).font(.app(.small)).foregroundStyle(.ink2) }
                            .padding(.trailing, r.removed ? 0 : 34)
                        if !r.text.isEmpty { Text(r.text).font(.app(.body)).foregroundStyle(r.removed ? .ink2 : .ink) }
                        if r.removed { RemovedNote(.review).padding(.top, 4) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 12).accessibilityElement(children: .combine)
                    .overlay(alignment: .topTrailing) { if !r.removed { ReportFlag(what: .init(target: .review, id: r.id, name: r.text.isEmpty ? "รีวิวของ \(r.buyerName)" : r.text), label: "รายงานรีวิวของ \(r.buyerName)").padding(.trailing, -12) } }
                }
                if all { MoreRows(list, taps: true) }
                else if list.total > few { Button("ดูรีวิวเพิ่ม") { withAnimation(.move) { all = true } }.buttonStyle(.line) }
            }
        }
        .onChange(of: first.items) { if let v = list.value, v.items.prefix(first.items.count) != first.items[...] { list.set(first) } }
    }
}
