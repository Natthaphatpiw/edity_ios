import SwiftUI

/// What people who hired said; `scores` adds the average for each side of the work.
struct ReviewsCard: View {
    let reviews: [OrderReview]
    var scores = false
    @State private var all = false
    private let first = 4

    static let sides: [(String, KeyPath<OrderReviewScores, Double>)] = [("ตอบไว", \.response), ("บริการ", \.service), ("ฝีมือ", \.skill), ("คุ้มราคา", \.value)]

    var body: some View {
        Card {
            CardHead("รีวิวล่าสุด")
            if reviews.isEmpty { Text("ยังไม่มีรีวิว รีวิวมาจากนายจ้างที่จ้างผ่าน Edity และงานจบแล้วเท่านั้น").font(.app(.small)).foregroundStyle(.ink2) }
            else {
                let counted = reviews.standing
                if scores, !counted.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(Self.sides, id: \.0) { name, side in
                            let v = counted.reduce(0) { $0 + $1.scores[keyPath: side] } / Double(counted.count)
                            HStack { Text(name).foregroundStyle(.ink2); Spacer(); Stars(value: v); Text(String(format: "%.1f", v)).fontWeight(.semibold).monospacedDigit().foregroundStyle(.ink) }.font(.app(.small)).padding(.vertical, 6)
                        }
                    }
                    .plate()
                }
                Rows(Array(reviews.prefix(all ? reviews.count : first))) { r in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) { Text(r.buyerName).font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(1); Stars(value: r.rating, size: 12); Spacer(minLength: 8); Text(Fmt.thai(r.at)).font(.app(.small)).foregroundStyle(.ink2) }
                            .padding(.trailing, r.removed ? 0 : 34)
                        if !r.text.isEmpty { Text(r.text).font(.app(.body)).foregroundStyle(r.removed ? .ink2 : .ink) }
                        if r.removed { RemovedNote(.review).padding(.top, 4) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 12).accessibilityElement(children: .combine)
                    .overlay(alignment: .topTrailing) { if !r.removed { ReportFlag(what: .init(target: .review, id: r.id, name: r.text.isEmpty ? "รีวิวของ \(r.buyerName)" : r.text), label: "รายงานรีวิวของ \(r.buyerName)").padding(.trailing, -12) } }
                }
                if !all, reviews.count > first { Button("ดูรีวิวทั้งหมด \(reviews.count) รายการ") { withAnimation(.move) { all = true } }.buttonStyle(.line) }
            }
        }
    }
}
