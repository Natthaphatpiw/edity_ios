import SwiftUI

/// The creator's own page as employers read it, field by field, with what is still missing before it can open.
struct HubProfileScreen: View {
    @State private var loader = Loader<HubProfile> { try await API.get("/v1/hub/profile") }
    @State private var f = ProfileDraft()
    @State private var saved = ProfileDraft()
    @State private var ready = false
    @State private var hiding = false

    private var published: Bool { loader.value?.creator?.status == "published" }
    private var dirty: Bool { ready && f != saved }

    var body: some View {
        Screen(published ? "โปรไฟล์ครีเอเตอร์" : "ลงทะเบียนครีเอเตอร์", refresh: dirty ? nil : { await loader.load(); take() }) {
            Load(loader) { p in
                if ready { form(p) } else { Color.clear.frame(height: 1).onAppear(perform: take) }
            } skeleton: { Card { Bone(height: 88); RowSkeleton(rows: 4) }; Card { RowSkeleton(rows: 4) } }
        } trailing: {
            if published {
                Menu {
                    Button("ดูแบบที่นายจ้างเห็น", systemImage: "eye") { look() }
                    if let h = loader.value?.creator?.handle { ShareLink(item: siteLink("/hire/creators/\(h)")) { Label("ส่งต่อลิงก์โปรไฟล์", systemImage: "square.and.arrow.up") } }
                    Button("ซ่อนโปรไฟล์ชั่วคราว", systemImage: "eye.slash") { hiding = true }
                } label: { RoundFace(symbol: "ellipsis") }
                .accessibilityLabel("ตัวเลือกของโปรไฟล์")
            }
        } bottom: {
            if ready { actions }
        }
        .asksBeforeLeaving(dirty)
        .sheet(isPresented: $hiding) { AskPanel(title: "ซ่อนโปรไฟล์ชั่วคราว", text: "นายจ้างจะค้นไม่เจอโปรไฟล์และบริการของคุณจนกว่าจะเปิดอีกครั้ง ข้อมูลที่กรอกไว้ยังอยู่ครบ", yes: "ซ่อนโปรไฟล์", no: "ยังก่อน") { try await save(false) } }
    }

    private func take() {
        guard let p = loader.value, !dirty else { return }
        f = ProfileDraft(p, user: Session.shared.user); saved = f; ready = true
    }
    private func look() { if let h = loader.value?.creator?.handle, !h.isEmpty { Router.shared.go(.creator(h)) } }

    private func save(_ publish: Bool? = nil) async throws {
        let p: HubProfile = try await API.send("PUT", "/v1/hub/profile", f.body(publish: publish))
        loader.set(p)
        f = ProfileDraft(p, user: Session.shared.user); saved = f
        Haptic.done()
        Toast.show(publish == true ? "เปิดโปรไฟล์แล้ว นายจ้างค้นเจอได้" : publish == false ? "ซ่อนโปรไฟล์แล้ว" : "บันทึกแล้ว")
        // the other places read the creator from the session
        await Session.shared.refresh()
    }

    @ViewBuilder private var actions: some View {
        if published {
            if dirty { ActionButton("บันทึก", busy: "กำลังบันทึก") { try await save() } } else { Button("ดูแบบที่นายจ้างเห็น", action: look).buttonStyle(.inkLarge) }
        } else {
            if !f.missing.isEmpty { Text("เหลืออีก \(f.missing.count) ข้อก่อนเปิดโปรไฟล์ได้").font(.app(.small)).foregroundStyle(.ink2) }
            ActionButton("บันทึกและเปิดโปรไฟล์", busy: "กำลังบันทึก") { try await save(true) }.disabled(!f.missing.isEmpty)
            if dirty { ActionButton("บันทึกฉบับร่าง", busy: "กำลังบันทึก", style: .lineLarge) { try await save() } }
        }
    }

    @ViewBuilder private func form(_ p: HubProfile) -> some View {
        ProfileChecklist(missing: f.missing, published: published)
        ProfileIdentity(f: $f)
        FormCard("แนวคอนเทนต์", sub: "นายจ้างกรองหาครีเอเตอร์จากสองอย่างนี้ เลือกเฉพาะที่ทำจริง") {
            Field("หมวดที่ทำ \(f.categories.count)/4") { ChipPicks(Labels.marketCategories, picked: $f.categories, max: 4) }
            Field("สไตล์คลิป \(f.styles.count)/4", help: "ไม่บังคับ") { ChipPicks(Labels.contentStyles, picked: $f.styles, max: 4) }
        }
        ProfileChannels(platforms: $f.platforms)
        FormCard("คนดูของคุณ", sub: "ไม่บังคับ แต่ช่วยให้นายจ้างและตัวช่วยหาครีเอเตอร์ของ Edity จับคู่งานได้ตรงขึ้น ดูได้จากหน้าสถิติของช่อง") {
            Field("สัดส่วนผู้หญิง") {
                HStack {
                    TextField("", text: Binding(get: { f.femalePct.map { String(Int($0)) } ?? "" }, set: { f.femalePct = Double($0.filter(\.isNumber)).map { min(100, $0) } }), prompt: Text("ไม่ระบุ").foregroundStyle(.muted)).keyboardType(.numberPad).monospacedDigit().accessibilityLabel("สัดส่วนผู้หญิง")
                    Text("%").foregroundStyle(.ink2)
                }
                .fieldBox()
            }
            Field("ช่วงอายุหลัก") { ChipPicks(LabelMap(AgeGroup.all.map { ($0.rawValue, $0.rawValue) }), picked: $f.ages) }
            TextInput("เล่าเพิ่มเกี่ยวกับคนดู", text: $f.audienceNote, prompt: "เช่น ส่วนใหญ่เป็นคุณแม่มือใหม่ในต่างจังหวัด", lines: 1...4, limit: 160)
        }
        FormCard("การรับงาน") {
            Field("รูปแบบที่รับ", help: "เลือกได้หลายแบบ นายจ้างที่จ่ายเป็นค่าคอมหรือส่งของแลกรีวิวจะเห็นว่าคุณรับหรือไม่") { ChipPicks(Labels.dealTypes, picked: $f.dealTypes) }
            NumberInput("ราคาเริ่มต้นต่อคลิป", value: $f.rateFrom, unit: "บาท", help: "เว้นว่างได้ ระบบจะใช้ราคาแพ็กเกจถูกสุดของบริการที่คุณลงแทน")
            RateHelp(f: $f)
            Field("ตอนนี้รับงานไหม") { ChipWrap { ForEach(Labels.availability.items) { a in Chip(a.label, on: f.availability == a.id) { f.availability = a.id } } } }
        }
        FormCard("ช่องทางติดต่อ", sub: "ไม่แสดงในโปรไฟล์ นายจ้างจะเห็นก็ต่อเมื่อสั่งงานและชำระเงินเข้า Safe Pay แล้วเท่านั้น") {
            TextInput("LINE ID", text: $f.line, limit: 60).textInputAutocapitalization(.never).autocorrectionDisabled()
            TextInput("เบอร์โทร", text: Binding(get: { f.phone }, set: { f.phone = $0.filter { $0.isNumber || "+- ".contains($0) } }), limit: 20) { Check.phoneProblem(f.phone) }.keyboardType(.phonePad).textContentType(.telephoneNumber)
            TextInput("อีเมลรับงาน", text: $f.email, limit: 120) { Check.emailProblem(f.email) }.keyboardType(.emailAddress).textContentType(.emailAddress).textInputAutocapitalization(.never).autocorrectionDisabled()
        }
    }
}

/// what employers need before the profile may open, each point ticked as it is filled in
private struct ProfileChecklist: View {
    let missing: [String]
    let published: Bool
    var body: some View {
        if !published {
            Card(.sky, spacing: 10) {
                CardHead("ต้องมีก่อนเปิดโปรไฟล์", sub: "กรอกเท่าที่มีก่อนได้ บันทึกเป็นฉบับร่างแล้วกลับมาต่อทีหลังได้")
                ForEach(Labels.profileField.items) { item in
                    let done = !missing.contains(item.id)
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Image(systemName: done ? "checkmark.circle.fill" : "circle").foregroundStyle(done ? .good : .n400).accessibilityHidden(true)
                        Text(item.label).foregroundStyle(done ? .n700 : .ink)
                    }
                    .font(.app(.body, done ? .regular : .medium)).accessibilityElement(children: .combine).accessibilityValue(done ? "ครบแล้ว" : "ยังไม่ครบ")
                }
                Text("ที่เหลือไม่บังคับ แต่โปรไฟล์ที่บอกสไตล์คลิป คนดู และราคา จะถูกจับคู่กับงานได้ตรงกว่า").font(.app(.small)).foregroundStyle(.n700)
            }
        } else if !missing.isEmpty { Note("ถ้าบันทึกตอนนี้ โปรไฟล์จะกลับเป็นฉบับร่างจนกว่าจะกรอกครบ ยังขาด \(missing.map { Labels.profileField[$0] }.joined(separator: " และ "))", .warn) }
    }
}
