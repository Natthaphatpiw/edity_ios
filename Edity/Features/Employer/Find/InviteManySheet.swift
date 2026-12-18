import SwiftUI

/// Invites several of the matched creators to a running campaign in one go.
struct InviteManySheet: View {
    let creators: [CreatorCard]
    // they are chosen in a menu, so all of them are needed
    @State private var campaigns = Loader<[Campaign]> { try await Pages<CampaignsPage>("/v1/employer/campaigns", ["open": "1"]).all() }
    @State private var target = ""
    @State private var picked: Set<String> = []
    @State private var trouble: String?
    @State private var limit: String?
    @State private var done: (id: String, invited: Int, missed: Int)?
    @Environment(\.dismiss) private var dismiss
    private struct Answer: Decodable { var invited: Double }

    var body: some View {
        Panel("ชวนหลายคนพร้อมกัน") {
            Load(campaigns, rows: 2) { open in
                if open.isEmpty {
                    Text("สร้างแคมเปญก่อน แล้วชวนคนในรายชื่อนี้ได้เลย รายชื่อยังอยู่ตอนกลับมา").font(.app(.body)).foregroundStyle(.ink2)
                    Button("สร้างแคมเปญ") { leave(.campaignNew(pack: nil)) }.buttonStyle(.inkLarge)
                } else if let d = done {
                    Text((d.invited > 0 ? "ชวนแล้ว \(d.invited) คน" : "ไม่มีใครถูกชวนเพิ่ม") + (d.missed > 0 ? " อีก \(d.missed) คนอยู่ในแคมเปญแล้วหรือปิดโปรไฟล์ไป" : "")).font(.app(.body)).foregroundStyle(.ink)
                    Button("ไปที่แคมเปญ") { leave(.campaign(d.id)) }.buttonStyle(.inkLarge)
                } else { form(open) }
            }
        }
        .onAppear { if picked.isEmpty { picked = Set(creators.map(\.id)) } }
    }

    @ViewBuilder private func form(_ open: [Campaign]) -> some View {
        let id = target.isEmpty ? open[0].id : target
        Field("คนที่จะชวน") { ChipWrap { ForEach(creators) { c in Chip(c.name, on: picked.contains(c.id)) { picked.formSymmetricDifference([c.id]) } } } }
        MenuInput("แคมเปญ", open.map { ($0.id, $0.title) }, value: Binding { id } set: { target = $0 })
        if let trouble { Note(trouble, .bad) }
        if let limit { PlanLimitNote(message: limit, leave: { dismiss() }) }
        ActionButton(picked.isEmpty ? "ชวน" : "ชวน \(picked.count) คน", busy: "กำลังชวน") {
            trouble = nil; limit = nil
            do {
                let r: Answer = try await API.send("POST", "/v1/employer/campaigns/\(id)/invite", ["creatorIds": Array(picked)])
                Haptic.done()
                done = (id, Int(r.invited), picked.count - Int(r.invited))
            } catch { if error.api?.needsPlan == true { limit = error.thai } else { trouble = error.thai } }
        }
        .disabled(picked.isEmpty)
    }

    private func leave(_ route: Route) { afterClosing({ dismiss() }) { Router.shared.go(route) } }
}
