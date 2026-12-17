import Observation
import SwiftUI

/// What the buyer has chosen of a service so far.
@MainActor @Observable
final class ServicePick {
    var tier: PackageTier?
    var handoff = false
    /// nil: whatever the package includes
    var adDays: Double?
    var note = ""

    func package(_ s: ServiceCard) -> ServicePackage? { s.packages.first { $0.tier == tier } ?? s.packages.first }
    /// the ad rights the package already talks about, as one of the lengths an order can hold
    func included(_ p: ServicePackage) -> Double {
        if p.usageRights.firstMatch(of: /1\s*ปี|365/) != nil { return 365 }
        let days = p.usageRights.firstMatch(of: /(\d+)\s*วัน/).flatMap { Double($0.1) } ?? 0
        return adRightsDays.last { $0.0 <= days }?.0 ?? 0
    }
    func days(_ p: ServicePackage) -> Double { adDays ?? included(p) }
    func work(_ p: ServicePackage) -> Double { p.price + (handoff ? Fees.shared.now.editableHandoffThb : 0) }
    func fee(_ p: ServicePackage, _ pct: Double) -> Double { (work(p) * pct / 100).rounded() }
    func total(_ p: ServicePackage, _ pct: Double) -> Double { work(p) + fee(p, pct) }

    func body(_ s: ServiceCard) -> JSONValue {
        guard let p = package(s) else { return .null }
        var b: [String: JSONValue] = ["serviceId": .string(s.id), "tier": .string(p.tier.rawValue), "editableHandoff": .bool(handoff), "sparkAdsDays": .number(days(p))]
        let n = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if !n.isEmpty { b["note"] = .string(n) }
        return .object(b)
    }
}

struct ServicePackages: View {
    let service: ServiceCard
    let own: Bool
    @Bindable var pick: ServicePick
    @State private var fees = Fees.shared

    var body: some View {
        if let p = pick.package(service) {
            Card(spacing: 18) {
                CardHead("แพ็กเกจ")
                VStack(spacing: 10) {
                    ForEach(service.packages, id: \.tier) { x in
                        OptionBox(title: x.name, text: "ส่งงานใน \(Int(x.days)) วัน แก้ได้ \(Int(x.revisions)) ครั้ง", foot: Fmt.baht(x.price), on: p.tier == x.tier) { withAnimation(.move) { pick.tier = x.tier } }
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    if !p.description.isEmpty { Text(p.description).font(.app(.body)).foregroundStyle(.ink) }
                    Points(p.deliverables)
                    if !p.usageRights.isEmpty { Text("สิทธิ์นำคลิปไปยิงแอด: \(p.usageRights)").font(.app(.small)).foregroundStyle(.ink2) }
                }
                if !own {
                    Hairline()
                    AdRightsPicker(days: Binding { pick.days(p) } set: { pick.adDays = $0 }, help: pick.days(p) > pick.included(p) ? "นานกว่าที่แพ็กเกจนี้รวมไว้ คุยกับครีเอเตอร์ในแชตของออเดอร์ก่อนชำระเงิน" : nil)
                    SwitchRow("รับไฟล์โปรเจกต์ด้วย +\(Fmt.baht(fees.now.editableHandoffThb))", sub: "เปิดใน Edity แล้วแก้ข้อความ ราคา หรือช่วงเปิดคลิปเองได้ โดยไม่ต้องถ่ายใหม่", on: $pick.handoff)
                    TextInput("บอกครีเอเตอร์เพิ่ม (ไม่บังคับ)", text: $pick.note, prompt: "สินค้า จุดขาย คำที่ห้ามพูด วันที่อยากให้โพสต์", lines: 3...8, limit: 1000)
                }
            }
        }
    }
}

/// what it comes to, line by line
struct ServiceTotal: View {
    let package: ServicePackage
    let pick: ServicePick
    let feePct: Double
    let own: Bool
    var body: some View {
        Card(.sky, spacing: 4) {
            if own {
                Text(Fmt.baht(package.price)).oneLine().font(.app(.title, .semibold)).monospacedDigit().foregroundStyle(.ink)
                Text("นี่คือบริการของคุณ").font(.app(.body)).foregroundStyle(.n700)
            } else {
                Text(package.name).font(.app(.lead, .semibold)).foregroundStyle(.ink)
                Pair("ราคาแพ็กเกจ", Fmt.baht(package.price))
                if pick.handoff { Pair("ไฟล์โปรเจกต์", Fmt.baht(Fees.shared.now.editableHandoffThb)) }
                Pair("ค่าบริการ Safe Pay \(pct(feePct))", Fmt.baht(pick.fee(package, feePct)))
                Pair("รวมที่ต้องชำระ", Fmt.baht(pick.total(package, feePct)), strong: true)
                Text("ยังไม่ตัดเงินตอนนี้ หน้าถัดไปมีข้อตกลงของงานให้อ่านก่อนชำระเข้า Safe Pay ครีเอเตอร์ได้รับเงินเมื่อคุณยืนยันงาน").font(.app(.small)).foregroundStyle(.n700).padding(.top, 6)
            }
        }
    }
}
