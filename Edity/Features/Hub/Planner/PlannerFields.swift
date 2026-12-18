import SwiftUI

/// The fields of a planner item, the same for a new one and one that is kept.
struct PlannerFields: View {
    let draft: PlannerDraft
    /// the kept item, for its reminder
    var item: PlannerItem?

    private var f: PlannerDraft.Fields { draft.f }
    private var income: Bool { f.kind == .income }

    var body: some View {
        if draft.id == nil, draft.work {
            FormCard("เริ่มจากแม่แบบ", sub: "ใส่ขั้นตอนของงานแบบนี้ให้ในเช็กลิสต์ แก้หรือลบทีหลังได้") {
                ChipWrap { ForEach(PlannerDraft.templates) { t in Chip(t.label, on: draft.template == t.id) { draft.pick(t) } } }
            }
        }
        Card(spacing: 18) {
            Segmented(Labels.plannerKind.items.map { (PlannerKind(rawValue: $0.id), $0.label) }, value: draft.bind(\.kind, .kind, now: true))
            TextInput(income ? "รายรับจากอะไร" : "ชื่อคลิปหรืองาน", text: draft.bind(\.title, .title), prompt: income ? "เช่น ค่าคอมมิชชันเดือนนี้" : f.kind == .job ? "เช่น รีวิวเซรั่มให้แบรนด์" : "เช่น 5 ของใช้ที่ซื้อซ้ำ",
                      error: draft.id != nil && f.title.trimmedText.isEmpty ? "ต้องมีชื่อ จึงจะบันทึกได้" : nil, limit: 120)
            if draft.work {
                Field("ถึงขั้นไหนแล้ว") { ChipPicks(Labels.plannerStatus, picked: Binding { [f.status] } set: { draft.set(\.status, .status, $0.first ?? .idea, now: true) }, single: true) }
            }
        }
        dateCard
        if draft.money { PlannerMoneyFields(draft: draft) }
        if draft.work { PlannerSteps(draft: draft) }
        Card(spacing: 18) {
            TextInput("โน้ต", text: draft.bind(\.notes, .notes), prompt: income ? "เลขอ้างอิง หรือสิ่งที่อยากจำไว้" : "บรีฟ มุมที่อยากเล่า ของที่ต้องเตรียม", lines: 4...12, limit: 4000)
            if draft.work { links }
        }
    }

    private var dateCard: some View {
        Card(spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 10) {
                    DayInput("วันที่", day: draft.bind(\.date, .date, now: true))
                    if draft.work { TimeInput("เวลา", time: draft.bind(\.time, .time, now: true)).disabled(f.date == nil).opacity(f.date == nil ? 0.42 : 1) }
                }
                Text(f.kind == .content ? "วันที่ตั้งใจจะโพสต์" : income ? "วันที่ได้รับ หรือวันที่นัดจ่าย" : "วันส่งงานหรือวันโพสต์ที่ตกลงกับนายจ้าง").font(.app(.small)).foregroundStyle(.ink2)
                if draft.work, draft.daysLate > 0, f.status != .posted { Text("เลยวันที่ตั้งไว้ \(draft.daysLate) วัน ยังไม่ได้โพสต์").font(.app(.small)).foregroundStyle(.bad) }
            }
            if let item, draft.work { ReminderRow(item: item) }
            if draft.work {
                Field("ลงที่ไหน") {
                    ChipWrap {
                        ForEach(Labels.platforms.items) { p in
                            let k = SocialPlatform(rawValue: p.id), on = f.platforms.contains(k)
                            PlatformChip(platform: k, on: on) { draft.set(\.platforms, .platforms, on ? f.platforms.filter { $0 != k } : f.platforms + [k], now: true) }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder private var links: some View {
        TextInput("ลิงก์ร่าง", text: draft.bind(\.draftUrl, .draftUrl), prompt: "https://", help: "ไฟล์หรือคลิปที่ส่งให้ตรวจก่อนโพสต์", error: bad(f.draftUrl)).modifier(LinkTyping())
        VStack(alignment: .leading, spacing: 4) {
            TextInput("ลิงก์โพสต์", text: draft.bind(\.postUrl, .postUrl), prompt: "https://", error: bad(f.postUrl)).modifier(LinkTyping())
            if draft.id != nil, case .good(let u) = PlannerDraft.link(f.postUrl), let url = URL(string: u) { Link("เปิดโพสต์", destination: url).font(.app(.small, .medium)).foregroundStyle(.skyDeep).frame(minHeight: Metrics.touch) }
        }
        if f.status == .posted || f.views > 0 || f.gmv > 0 {
            NumberInput("ยอดวิว", value: draft.bind(\.views, .views), unit: "วิว", help: "ใช้คิดค่าเฉลี่ยในมีเดียคิท")
            NumberInput("ยอดขายจากตะกร้า", value: draft.bind(\.gmv, .gmv), unit: "บาท", help: "จดไว้ตอบแบรนด์")
        }
    }

    private func bad(_ s: String) -> String? { PlannerDraft.link(s) == .bad ? "ลิงก์นี้ยังไม่ถูก ลองวางลิงก์เต็มที่ขึ้นต้นด้วย https://" : nil }
}

private struct LinkTyping: ViewModifier { func body(content: Content) -> some View { content.keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled() } }

private struct PlatformChip: View {
    let platform: SocialPlatform
    let on: Bool
    let action: () -> Void
    var body: some View {
        Button { Haptic.pick(); action() } label: {
            HStack(spacing: 7) { PlatformMark(platform, 18); Text(Labels.platforms[platform]).font(.app(.small, on ? .medium : .regular)).lineLimit(1).minimumScaleFactor(0.97) }
                .foregroundStyle(on ? .white : .n700).padding(.horizontal, 14).frame(minHeight: Metrics.touch).background(on ? Color.ink : .n100, in: .capsule)
        }
        .buttonStyle(Press()).accessibilityElement(children: .ignore).accessibilityLabel(Labels.platforms[platform]).accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }
}

/// Who pays, how far the deal is, and how much.
private struct PlannerMoneyFields: View {
    let draft: PlannerDraft
    private var f: PlannerDraft.Fields { draft.f }

    var body: some View {
        Card(spacing: 18) {
            TextInput(f.kind == .income ? "ได้จากใคร" : "แบรนด์หรือนายจ้าง", text: draft.bind(\.brand, .brand), prompt: "ไม่บังคับ", limit: 60)
            if f.kind == .job {
                if let h = history { Text(h).font(.app(.small)).foregroundStyle(.ink).plate() }
                TextInput("ติดต่อทางไหน", text: draft.bind(\.clientContact, .clientContact), prompt: "เช่น LINE หรือเบอร์ของคนที่คุยด้วย", limit: 120)
                MenuInput("ดีลถึงขั้นไหน", Labels.crmStages.items.map { (CrmStage(rawValue: $0.id), $0.label) }, value: draft.bind(\.crmStage, .crmStage, now: true))
            }
            MenuInput("รูปแบบค่าตอบแทน", [(nil, "ไม่ระบุ")] + Labels.dealTypes.items.map { (DealType(rawValue: $0.id) as DealType?, $0.label) }, value: draft.bind(\.dealType, .dealType, now: true))
            NumberInput("จำนวนเงิน", value: draft.bind(\.amount, .amount), unit: "บาท", help: f.kind == .job ? "ถ้าเป็นสินค้าแลกรีวิว เว้นว่างไว้ได้" : nil)
            if f.amount > 0 {
                Segmented([(false, Labels.payStatus["waiting"]), (true, Labels.payStatus["paid"])], value: Binding { f.pay == .paid } set: { draft.set(\.pay, .pay, $0 ? .paid : .waiting, now: true) })
                if f.pay == .waiting, draft.daysLate > 0 { Text("เลยวันที่ตั้งไว้ \(draft.daysLate) วัน ยังไม่ได้รับเงิน").font(.app(.small)).foregroundStyle(.bad) }
            }
        }
    }

    /// earlier work with the same client: how often, the last fee, and how fast they pay
    private var history: String? {
        let name = f.brand.trimmedText.lowercased()
        guard let id = draft.id, !name.isEmpty else { return nil }
        let past = PlannerStore.shared.items.filter { $0.id != id && $0.kind == .job && $0.brand.trimmedText.lowercased() == name }
        guard !past.isEmpty else { return nil }
        let last = past.filter { $0.amount > 0 }.max { ($0.day ?? $0.createdAt) < ($1.day ?? $1.createdAt) }
        let waits = past.compactMap { i -> Double? in
            guard let a = Fmt.date(i.postedAt), let b = Fmt.date(i.paidAt) else { return nil }
            return max(0, b.timeIntervalSince(a) / 86_400)
        }
        var s = "เคยทำงานด้วยกัน \(past.count) ครั้ง"
        if let last { s += " ล่าสุด \(Fmt.baht(last.amount))" }
        if !waits.isEmpty { s += " จ่ายเงินหลังโพสต์เฉลี่ย \(Int((waits.reduce(0, +) / Double(waits.count)).rounded())) วัน" }
        if let c = past.compactMap(\.clientContact).first(where: { !$0.isEmpty }) { s += " ติดต่อทาง \(c)" }
        return s
    }
}
