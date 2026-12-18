import SwiftUI

struct MyEmployer: Decodable { var employer: EmployerProfile? }

/// The employer's side of Edity. Someone new says who is hiring; after that the screen starts with what waits for them.
struct EmployerScreen: View {
    @State private var mine = Loader<MyEmployer> { try await API.get("/v1/employer/profile") }
    @State private var session = Session.shared

    var body: some View {
        EmployerGate {
            if let v = mine.value {
                if let e = v.employer { EmployerDesk(employer: e) } else { EmployerStart { mine.set(MyEmployer(employer: $0)) } }
            } else {
                Screen("สำหรับนายจ้าง") {
                    Card { if case .failed(let t) = mine.phase { Trouble(text: t) { Task { await mine.load() } } } else { RowSkeleton().accessibilityElement(children: .ignore).accessibilityLabel("กำลังโหลด") } }
                }
            }
        }
        .task(id: session.user?.id) { if session.signedIn { await mine.load() } }
    }
}

/// First visit: the three things Edity needs to know about who is hiring.
private struct EmployerStart: View {
    let done: (EmployerProfile) -> Void
    @State private var name = ""
    @State private var kind: [EmployerKind] = [.shop]
    @State private var categories: [MarketCategory] = []
    @State private var bad: String?
    @FocusState private var typing: Bool

    var body: some View {
        Screen("สำหรับนายจ้าง") {
            VStack(alignment: .leading, spacing: 6) {
                Text("เริ่มจากบอกว่าใครเป็นคนจ้าง").font(.app(.title, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                Text("ครีเอเตอร์จะเห็นชื่อนี้บนประกาศงานของคุณ ใช้เวลาไม่ถึงนาที ข้อมูลที่เหลือกลับมาเติมทีหลังได้ในหน้าข้อมูลนายจ้าง").font(.app(.body)).foregroundStyle(.n700)
            }
            .padding(.horizontal, 4).padding(.bottom, 4)
            Card(spacing: 20) {
                TextInput("ชื่อร้านหรือแบรนด์", text: $name, prompt: "เช่น สบู่บ้านสวน", error: bad, limit: 60) { Check.short(name, 2, "ใส่ชื่อร้านหรือแบรนด์ อย่างน้อย 2 ตัวอักษร") }.textContentType(.organizationName).focused($typing).onChange(of: name) { bad = nil }
                Field("ประเภท") { ChipPicks(Labels.employerKinds, picked: $kind, single: true) }
                Field("หมวดสินค้า", help: "ไม่บังคับ เลือกได้ไม่เกิน 4") { ChipPicks(productCategories, picked: $categories, max: 4) }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("ยังไม่กรอกก็ค้นหาและเก็บรายชื่อครีเอเตอร์ได้ ชื่อนี้จำเป็นตอนลงประกาศงานเท่านั้น").font(.app(.small)).foregroundStyle(.ink2)
                TextLink("ข้ามไปหาครีเอเตอร์ก่อน") { Router.shared.go(.employerFind) }
            }
            .padding(.horizontal, 4)
        } bottom: {
            ActionButton("เริ่มใช้งาน", busy: "กำลังบันทึก") {
                let n = name.trimmingCharacters(in: .whitespaces)
                guard n.count >= 2 else { bad = "ใส่ชื่อร้านหรือแบรนด์ อย่างน้อย 2 ตัวอักษร"; typing = true; return }
                typing = false
                let body: JSONValue = ["name": .string(n), "kind": .string(kind.first?.rawValue ?? "shop"), "categories": .list(categories.map { .string($0.rawValue) })]
                let r: MyEmployer = try await API.send("PUT", "/v1/employer/profile", body)
                Haptic.done()
                if let e = r.employer { withAnimation(.move) { done(e) } }
            }
        }
    }
}
