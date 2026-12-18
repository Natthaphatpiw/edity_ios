import SwiftUI

/// Who is hiring. The shop's part shows on job posts; the contact person reaches a creator only inside an order.
struct EmployerProfileScreen: View {
    @State private var mine = Loader<MyEmployer> { try await API.get("/v1/employer/profile") }
    var body: some View {
        EmployerGate {
            Group {
                if let v = mine.value { EmployerProfileForm(saved: v.employer) }
                else {
                    Screen("ข้อมูลนายจ้าง") { Card { if case .failed(let t) = mine.phase { Trouble(text: t) { Task { await mine.load() } } } else { RowSkeleton().accessibilityElement(children: .ignore).accessibilityLabel("กำลังโหลด") } } }
                }
            }
            .task { if mine.value == nil { await mine.load() } }
        }
    }
}

private struct EmployerProfileForm: View {
    private enum Part: Hashable { case name, shop, website }
    @State var saved: EmployerProfile?
    @State private var f: EmployerProfile
    @State private var kept: EmployerProfile
    @State private var errors: [Part: String] = [:]
    @State private var done = false
    @FocusState private var focus: Part?

    init(saved: EmployerProfile?) {
        _saved = State(initialValue: saved)
        var p = saved ?? EmployerProfile()
        if p.kind.rawValue.isEmpty { p.kind = .shop }
        _f = State(initialValue: p)
        _kept = State(initialValue: p)
    }

    var body: some View {
        Screen("ข้อมูลนายจ้าง") {
            Text("ครีเอเตอร์เห็นข้อมูลร้านบนประกาศงานของคุณ ยิ่งรู้ว่าใครจ้าง ก็ยิ่งกล้ายื่นข้อเสนอ").font(.app(.small)).foregroundStyle(.n700).padding(.horizontal, 4)
            seen
            FormCard("ร้านหรือแบรนด์", sub: "ส่วนนี้ครีเอเตอร์เห็นบนประกาศงานของคุณ") {
                PictureInput("โลโก้หรือรูปร้าน", address: Binding { f.logo ?? "" } set: { f.logo = $0 }, shape: .round)
                TextInput("ชื่อร้านหรือแบรนด์", text: $f.name, error: errors[.name], limit: 60) { badName }.textContentType(.organizationName).focused($focus, equals: .name)
                Field("ประเภท") { ChipPicks(Labels.employerKinds, picked: Binding { [f.kind] } set: { f.kind = $0.first ?? f.kind }, single: true) }
                TextInput("เกี่ยวกับร้าน", text: $f.about, help: "ไม่บังคับ ขายอะไร ขายมานานแค่ไหน ลูกค้าเป็นใคร เขียนสั้น ๆ พอ", lines: 3...9, limit: 600)
                Field("หมวดสินค้า", help: "ไม่บังคับ เลือกได้ไม่เกิน 4") { ChipPicks(productCategories, picked: $f.categories, max: 4) }
                TextInput("จังหวัด", text: $f.city, prompt: "เช่น เชียงใหม่", help: "ไม่บังคับ", limit: 60).textContentType(.addressState)
            }
            FormCard("ช่องทางขาย", sub: "ให้ครีเอเตอร์เปิดดูสินค้าจริงก่อนตัดสินใจรับงาน") {
                address("ลิงก์ร้าน", $f.shopUrl, "shopee.co.th/ชื่อร้าน", "ไม่บังคับ ร้านใน TikTok Shop, Shopee, Lazada หรือ LINE OA", .shop)
                address("เว็บไซต์", $f.website, "www.ชื่อร้าน.com", "ไม่บังคับ", .website)
            }
            FormCard("ผู้ติดต่อ", sub: "ไม่แสดงต่อสาธารณะ ครีเอเตอร์จะได้ข้อมูลนี้เฉพาะในออเดอร์ที่ตกลงจ้างกันแล้วเท่านั้น") {
                TextInput("ชื่อผู้ติดต่อ", text: $f.contactName, help: "ไม่บังคับ", limit: 60).textContentType(.name)
                TextInput("LINE ID", text: $f.contactLine, help: "ไม่บังคับ", limit: 60).textInputAutocapitalization(.never).autocorrectionDisabled()
                TextInput("เบอร์โทร", text: Binding { f.contactPhone } set: { f.contactPhone = $0.filter { $0.isASCII && $0.isNumber || "+- ".contains($0) } }, help: "ไม่บังคับ", limit: 20) { Check.phoneProblem(f.contactPhone) }.keyboardType(.phonePad).textContentType(.telephoneNumber)
            }
            if done { TextLink("ลงประกาศงาน") { Router.shared.go(.jobNew) }.padding(.horizontal, 4) }
        } bottom: {
            ActionButton(saved == nil ? "บันทึกและเริ่มใช้งาน" : "บันทึกข้อมูล", busy: "กำลังบันทึก", ticks: true) { try await save() }.disabled(saved != nil && f == kept)
        }
        .asksBeforeLeaving(f != kept)
        .onChange(of: f) { old, new in
            if old.name != new.name { errors[.name] = nil }
            if old.shopUrl != new.shopUrl { errors[.shop] = nil }
            if old.website != new.website { errors[.website] = nil }
        }
    }

    /// what a creator reads beside a job post, as it is typed
    private var seen: some View {
        let name = f.name.trimmingCharacters(in: .whitespaces), about = f.about.trimmingCharacters(in: .whitespacesAndNewlines)
        return Card {
            Text("ครีเอเตอร์จะเห็นบนประกาศงาน").font(.app(.small)).foregroundStyle(.ink2)
            HStack(spacing: 14) {
                Avatar(name.isEmpty ? "?" : name, image: f.logo, size: 56)
                VStack(alignment: .leading, spacing: 1) {
                    Text(name.isEmpty ? "ยังไม่ได้ใส่ชื่อ" : name).font(.app(.lead, .semibold)).foregroundStyle(name.isEmpty ? .ink2 : .ink)
                    Text([Labels.employerKinds[f.kind], f.city.trimmingCharacters(in: .whitespaces)].filter { !$0.isEmpty }.joined(separator: ", ")).font(.app(.small)).foregroundStyle(.ink2)
                }
            }
            if !about.isEmpty { Text(about).font(.app(.small)).foregroundStyle(.ink).lineLimit(4) }
            if let s = saved {
                Hairline()
                FactLine("ลงประกาศแล้ว \(Fmt.number(s.jobsPosted)) งาน", s.hires > 0 ? "จ้างผ่าน Edity แล้ว \(Fmt.number(s.hires)) งาน" : "ยังไม่เคยจ้างผ่าน Edity")
            }
        }
    }

    private func address(_ title: String, _ text: Binding<String>, _ prompt: String, _ help: String, _ part: Part) -> some View {
        TextInput(title, text: text, prompt: prompt, help: help, error: errors[part], limit: 200) { Check.linkProblem(text.wrappedValue) }.keyboardType(.URL).textContentType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled().focused($focus, equals: part)
    }

    private var badName: String? { Check.short(f.name, 2, "ใส่ชื่อร้านหรือแบรนด์ อย่างน้อย 2 ตัวอักษร") }

    private func save() async throws {
        func clean(_ s: String) -> String { s.trimmingCharacters(in: .whitespacesAndNewlines) }
        if let badName { errors[.name] = badName; focus = .name; Haptic.failed(); throw Unready() }
        focus = nil
        let shop = clean(f.shopUrl), site = clean(f.website)
        let body: JSONValue = [
            "name": .string(clean(f.name)), "kind": .string(f.kind.rawValue), "logo": .string(f.logo ?? ""), "about": .string(f.about),
            "categories": .list(f.categories.map { .string($0.rawValue) }), "city": .string(f.city), "shopUrl": .string(shop), "website": .string(site),
            "contactName": .string(f.contactName), "contactLine": .string(f.contactLine), "contactPhone": .string(f.contactPhone),
        ]
        let r: MyEmployer = try await API.send("PUT", "/v1/employer/profile", body)
        guard let out = r.employer else { throw Unready() }
        saved = out
        // the server keeps a link only when it is a real address; say so instead of dropping it quietly
        let lostShop = !shop.isEmpty && out.shopUrl.isEmpty, lostSite = !site.isEmpty && out.website.isEmpty
        kept = out
        var next = out
        if lostShop { next.shopUrl = f.shopUrl }
        if lostSite { next.website = f.website }
        f = next
        done = true
        guard lostShop || lostSite else { return }
        // after the change above has cleared the old messages
        try? await Task.sleep(for: .milliseconds(60))
        if lostShop { errors[.shop] = "ลิงก์นี้ใช้ไม่ได้ จึงยังไม่ได้บันทึก ตรวจว่าพิมพ์ครบ เช่น shopee.co.th/ชื่อร้าน" }
        if lostSite { errors[.website] = "ลิงก์นี้ใช้ไม่ได้ จึงยังไม่ได้บันทึก ตรวจว่าพิมพ์ครบ เช่น www.ชื่อร้าน.com" }
        Toast.show("บันทึกส่วนอื่นแล้ว แต่มีลิงก์ที่ใช้ไม่ได้ ดูที่ช่องลิงก์", .bad)
        throw Unready()
    }
}
