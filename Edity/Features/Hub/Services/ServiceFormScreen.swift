import SwiftUI

/// One service: what it is, up to three packages, and the questions buyers always ask.
struct ServiceFormScreen: View {
    let id: String?
    private struct Start { let service: CreatorService?; let profile: HubProfile }
    @State private var start: Loader<Start>

    init(id: String?) {
        self.id = id
        _start = State(initialValue: Loader {
            async let p: HubProfile = API.get("/v1/hub/profile")
            guard let id else { return Start(service: nil, profile: try await p) }
            let all: Paged<CreatorService> = try await API.get("/v1/hub/services")
            return Start(service: all.items.first { $0.id == id }, profile: try await p)
        })
    }

    var body: some View {
        if let s = start.value, id == nil || s.service?.removed == false { ServiceEditor(service: s.service, profile: s.profile) } else {
            Screen(id == nil ? "ลงบริการใหม่" : "แก้ไขบริการ") {
                Load(start) { s in Card { EmptyNote(.store, s.service?.title ?? "ไม่พบบริการนี้ในบัญชีของคุณ", s.service == nil ? nil : Labels.removedNotes[RemovableTarget.service], button: "กลับไปรายการบริการ") { Router.shared.back() } } } skeleton: { ForEach(0..<2, id: \.self) { _ in Card { RowSkeleton(rows: 4) } } }
            }
        }
    }
}

private struct ServiceEditor: View {
    let service: CreatorService?
    @State private var profile: HubProfile
    @State private var f: ServiceDraft
    @State private var first: ServiceDraft
    /// the packages before Edity's suggestion took their place
    @State private var before: [ServiceDraft.Pack]?
    @State private var tried = false
    @State private var fees = Fees.shared
    @Environment(\.dismiss) private var dismiss

    init(service: CreatorService?, profile: HubProfile) {
        self.service = service
        let d = ServiceDraft(service, profile)
        _profile = State(initialValue: profile); _f = State(initialValue: d); _first = State(initialValue: d)
    }

    private var live: Bool { service?.status == "published" }
    private var open: Bool { profile.creator?.status == "published" }
    private var fee: Double { Session.shared.isPro ? fees.now.creatorProPct : fees.now.creatorPct }

    var body: some View {
        ScrollViewReader { scroll in
            Screen(service == nil ? "ลงบริการใหม่" : "แก้ไขบริการ") {
                if service == nil { Text("หนึ่งบริการคือหนึ่งอย่างที่คุณรับทำ ถ้ารับหลายแบบ แยกเป็นหลายบริการจะหาเจอง่ายกว่า").font(.app(.small)).foregroundStyle(.n700).padding(.horizontal, 4) }
                if tried, !f.problems.isEmpty {
                    VStack(alignment: .leading, spacing: 4) { Text("ยังกรอกไม่ครบ").fontWeight(.semibold); ForEach(f.problems, id: \.self) { Text($0) } }
                        .font(.app(.small)).foregroundStyle(.bad).padding(14).frame(maxWidth: .infinity, alignment: .leading).background(.badTint, in: .rect(cornerRadius: 16, style: .continuous)).id("problems")
                }
                about
                packages
                questions
            } trailing: {
                if live, let id = service?.id { RoundButton("eye", "ดูหน้าขาย") { Router.shared.go(.service(id)) } }
            } bottom: {
                if live { ActionButton("บันทึก", busy: "กำลังบันทึก") { try await save(false, scroll) } } else {
                    if !open { HStack(spacing: 6) { Text("เปิดขายได้เมื่อเปิดโปรไฟล์แล้ว").font(.app(.small)).foregroundStyle(.ink2); TextLink("เปิดโปรไฟล์") { Router.shared.go(.hubProfile) } } }
                    ActionButton("บันทึกและเปิดขาย", busy: "กำลังบันทึก") { try await save(true, scroll) }.disabled(!open)
                    ActionButton("บันทึกฉบับร่าง", busy: "กำลังบันทึก", style: .lineLarge) { try await save(false, scroll) }
                }
            }
        }
        .asksBeforeLeaving(f != first)
        .task { await fees.load(); if !open, let p: HubProfile = try? await API.get("/v1/hub/profile") { profile = p } }
    }

    private func save(_ publish: Bool, _ scroll: ScrollViewProxy) async throws {
        withAnimation(.move) { tried = true }
        guard f.problems.isEmpty else {
            Haptic.failed()
            try? await Task.sleep(for: .milliseconds(60))
            withAnimation(.move) { scroll.scrollTo("problems", anchor: .top) }
            return
        }
        let _: JSONValue = try await API.send(service == nil ? "POST" : "PUT", "/v1/hub/services" + (service.map { "/" + $0.id } ?? ""), f.body(publish: publish))
        Haptic.done()
        Toast.show(publish ? "เปิดขายแล้ว" : live ? "บันทึกแล้ว" : "บันทึกฉบับร่างแล้ว")
        dismiss()
    }

    private var about: some View {
        FormCard("บริการนี้คืออะไร") {
            TextInput("ชื่อบริการ", text: $f.title, help: "บอกสิ่งที่ลูกค้าได้ เช่น รีวิวสกินแคร์ลง TikTok 1 คลิป พร้อมปักตะกร้า", error: tried && ServiceDraft.length(f.title) < 8 ? "อย่างน้อย 8 ตัวอักษร" : nil, lines: 1...3, limit: 100)
            Field("หมวด") { ChipPicks(Labels.marketCategories, picked: Binding { [f.category] } set: { if let c = $0.first { f.category = c } }, single: true) }
            Field("ลงงานที่ช่องไหน", error: tried && f.platforms.isEmpty ? "เลือกอย่างน้อยหนึ่งที่" : nil) { ChipPicks(Labels.platforms, picked: $f.platforms, max: 4) }
            TextInput("รายละเอียด", text: $f.description, help: "ทำอะไรให้บ้าง ขั้นตอนเป็นอย่างไร ต้องการอะไรจากลูกค้า (สินค้า บรีฟ ข้อห้าม)", error: tried && ServiceDraft.length(f.description) < 30 ? "อย่างน้อย 30 ตัวอักษร" : nil, lines: 5...16, limit: 3000)
            Field("รูปปก", help: "ไม่บังคับ ภาพจากคลิปที่เคยทำ ช่วยให้นายจ้างเห็นงานก่อนกดเข้ามา") { PictureInput("ใส่รูปปก", address: $f.cover) }
        }
    }

    private var packages: some View {
        FormCard("แพ็กเกจและราคา", sub: "ใส่ได้ 1 ถึง 3 แบบ ราคาที่ตั้งคือราคาที่นายจ้างเห็น คุณได้รับหลังหักค่าบริการ \(pct(fee)) เมื่องานจบ") {
            OfferBox(before == nil ? "ยังไม่แน่ใจเรื่องราคา ให้ Edity เสนอ 3 แพ็กเกจจากผู้ติดตามและยอดดูในโปรไฟล์ของคุณ" : "ใส่ให้แล้ว 3 แพ็กเกจ แก้ราคาและรายละเอียดได้ทุกช่อง", button: before == nil ? "ช่วยตั้ง 3 แพ็กเกจ" : "กลับไปแบบเดิม", busy: "กำลังคิดราคา", action: {
                if let old = before { withAnimation(.move) { f.packages = old; before = nil } } else {
                    let packs = try await f.threePacks(profile)
                    withAnimation(.move) { before = f.packages; f.packages = packs }
                }
            }) { Text(Coach.note).font(.app(.small)).foregroundStyle(.n700) }
            ForEach(Array(f.packages.enumerated()), id: \.element.id) { i, p in
                VStack(alignment: .leading, spacing: 16) {
                    if i > 0 { Hairline() }
                    HStack {
                        Text("แพ็กเกจ \(i + 1)").font(.app(.lead, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                        Spacer()
                        if f.packages.count > 1 { Button("เอาออก", systemImage: "trash") { withAnimation(.move) { f.packages.removeAll { $0.id == p.id } } }.font(.app(.small)).foregroundStyle(.ink2).frame(minHeight: Metrics.touch).buttonStyle(.plain).accessibilityLabel("เอาแพ็กเกจ \(i + 1) ออก") }
                    }
                    PackFields(pack: pack(p), tried: tried, fee: fee, buyerPct: fees.now.buyerPct)
                }
            }
            if f.packages.count < 3 { Button("เพิ่มแพ็กเกจ", systemImage: "plus") { withAnimation(.move) { f.packages.append(ServiceDraft.empty(f.packages.count)) } }.buttonStyle(.lineSmall) }
        }
    }

    /// by id, so a package taken away while its field is open cannot be written to
    private func pack(_ p: ServiceDraft.Pack) -> Binding<ServiceDraft.Pack> {
        Binding { f.packages.first { $0.id == p.id } ?? p } set: { new in if let i = f.packages.firstIndex(where: { $0.id == p.id }) { f.packages[i] = new } }
    }
    private func question(_ q: ServiceDraft.Question) -> Binding<ServiceDraft.Question> {
        Binding { f.faq.first { $0.id == q.id } ?? q } set: { new in if let i = f.faq.firstIndex(where: { $0.id == q.id }) { f.faq[i] = new } }
    }

    private var questions: some View {
        FormCard("คำถามที่ลูกค้าถามบ่อย", sub: "ไม่บังคับ ตอบไว้ก่อนช่วยลดการถามซ้ำ เช่น ต้องส่งสินค้าไปที่ไหน รับสินค้ากลุ่มไหนบ้าง") {
            ForEach(Array(f.faq.enumerated()), id: \.element.id) { i, q in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("ข้อที่ \(i + 1)").font(.app(.body, .medium)).foregroundStyle(.ink)
                        Spacer()
                        Button { withAnimation(.move) { f.faq.removeAll { $0.id == q.id } } } label: { Image(systemName: "trash").font(.system(size: 16)).foregroundStyle(.ink2).frame(width: 44, height: 44) }.accessibilityLabel("ลบข้อที่ \(i + 1)")
                    }
                    TextInput("คำถาม", text: question(q).q, lines: 1...3, limit: 120)
                    TextInput("คำตอบ", text: question(q).a, lines: 2...6, limit: 400)
                }
            }
            if f.faq.count < 6 { Button("เพิ่มคำถาม", systemImage: "plus") { withAnimation(.move) { f.faq.append(.init()) } }.buttonStyle(.lineSmall) }
        }
    }
}

private struct PackFields: View {
    @Binding var pack: ServiceDraft.Pack
    let tried: Bool
    let fee: Double
    let buyerPct: Double

    var body: some View {
        TextInput("ชื่อแพ็กเกจ", text: $pack.name, limit: 40)
        VStack(alignment: .leading, spacing: 6) {
            NumberInput("ราคา", value: $pack.price, unit: "บาท")
            if tried, !pack.priceOk { Text("100 ถึง 1,000,000 บาท").font(.app(.small)).foregroundStyle(.bad) }
            else if pack.price >= 100 { Text("คุณได้รับ \(Fmt.baht(pack.price * (1 - fee / 100))) นายจ้างจ่าย \(Fmt.baht(pack.price * (1 + buyerPct / 100))) (รวมค่าบริการฝั่งนายจ้าง \(pct(buyerPct)))").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2) }
        }
        VStack(alignment: .leading, spacing: 6) {
            LinesInput("ลูกค้าได้อะไร", lines: $pack.deliverables, prompt: "เช่น คลิปแนวตั้ง 30-45 วินาที 1 คลิป")
            if tried, pack.lines.isEmpty { Text("ใส่อย่างน้อยหนึ่งข้อ").font(.app(.small)).foregroundStyle(.bad) }
        }
        ViewThatFits(in: .horizontal) { HStack(alignment: .top, spacing: 12) { span }; VStack(spacing: 16) { span } }
        TextInput("สิทธิ์ยิงโฆษณา", text: $pack.usageRights, prompt: "เช่น 30 วัน หรือ ไม่รวม", help: "แบรนด์นำคลิปของคุณไปใช้เป็นโฆษณาได้นานแค่ไหน ถ้าไม่รวมในราคา ให้เขียนว่า ไม่รวม", limit: 120)
        TextInput("คำอธิบายสั้น", text: $pack.description, prompt: "แพ็กเกจนี้เหมาะกับใคร", lines: 1...4, limit: 200)
    }

    @ViewBuilder private var span: some View {
        NumberInput("ส่งงานภายใน", value: Binding(get: { pack.days }, set: { pack.days = min(90, $0) }), unit: "วัน").frame(minWidth: 130)
        NumberInput("แก้งานได้", value: Binding(get: { pack.revisions }, set: { pack.revisions = min(10, $0) }), unit: "ครั้ง").frame(minWidth: 130)
    }
}
