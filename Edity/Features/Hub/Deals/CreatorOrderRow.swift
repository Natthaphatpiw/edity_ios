import SwiftUI

/// What the creator does next with an order, and whether it waits for them.
struct CreatorNext {
    var mine = false
    let text: String
}

extension Order {
    /// what the creator receives in all
    @MainActor var creatorNet: Double { price - creatorFee + (editableHandoff == true ? Fees.shared.now.editableHandoffCreatorThb : 0) }

    var creatorNext: CreatorNext {
        if stuck { return .init(text: "ไปต่อไม่ได้เพราะแชตปิดอยู่ ยกเลิกออเดอร์นี้ได้") }
        switch status {
        case .awaitingPayment: return .init(text: "รอแบรนด์ชำระเงิน ยังไม่ต้องเริ่มทำ")
        case .inProgress:
            if termsOpen, (creatorAgreedAt ?? "").isEmpty { return .init(mine: true, text: "อ่านข้อตกลงแล้วกดตกลงก่อนเริ่มงาน") }
            if sendsProduct == true, (productReceivedAt ?? "").isEmpty { return (trackingNo ?? "").isEmpty ? .init(text: "รอแบรนด์ส่งสินค้า") : .init(mine: true, text: "ได้รับสินค้าแล้วกดยืนยัน กำหนดส่งจะเริ่มนับ") }
            return .init(mine: true, text: "ทำคลิปแล้วส่งให้ตรวจ" + ((dueAt ?? "").isEmpty ? "" : " ภายใน \(Fmt.thai(dueAt))"))
        case .revisionRequested: return .init(mine: true, text: "แบรนด์ขอแก้ แก้แล้วส่งใหม่")
        case .draftSubmitted: return .init(text: "ส่งร่างแล้ว รอแบรนด์ตรวจ")
        case .draftApproved: return .init(mine: true, text: "ร่างผ่านแล้ว ลงโพสต์แล้วส่งลิงก์")
        case .posted: return missesSpark ? .init(mine: true, text: "ส่งรหัสโฆษณา TikTok ให้แบรนด์") : .init(text: "รอแบรนด์ยืนยันโพสต์ แล้วเงินจะถูกปล่อย")
        case .completed:
            if missesSpark { return .init(mine: true, text: "งานจบแล้ว เหลือส่งรหัสโฆษณาให้แบรนด์") }
            if missesProject { return .init(mine: true, text: "งานจบแล้ว เหลือแนบไฟล์โปรเจกต์") }
            return .init(text: "งานจบแล้ว")
        default:
            let hint = Labels.orderStatusHint[status]
            return .init(text: hint.isEmpty ? Labels.orderStatus[status] : hint)
        }
    }
}

struct CreatorOrderRow: View {
    let o: Order
    var body: some View {
        let next = o.creatorNext
        Button { Router.shared.go(.order(o.id)) } label: {
            Beside(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(o.title).font(.app(.body, .medium)).foregroundStyle(.ink)
                    Text(o.buyerName).font(.app(.small)).foregroundStyle(.ink2)
                    Text(next.text).font(.app(.small, next.mine ? .medium : .regular)).foregroundStyle(next.mine ? .ink : .ink2)
                    Tag(Labels.orderStatus[o.status], next.mine ? .sky : o.status == .completed ? .good : .plain)
                }
                .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                EndColumn(spacing: 0) { Text(Fmt.baht(o.creatorNet)).oneLine().font(.app(.lead, .semibold)).monospacedDigit().foregroundStyle(.ink); Text("คุณได้รับ").font(.app(.small)).foregroundStyle(.ink2) }
            }
            .padding(.vertical, 12).contentShape(.rect)
        }
        .buttonStyle(RowPress()).accessibilityElement(children: .combine).accessibilityAddTraits(.isButton)
    }
}
