import SwiftUI

/// The employer's campaigns: the ones running first, the finished ones below.
struct CampaignsScreen: View {
    @State private var list = Loader<Paged<Campaign>> { try await API.get("/v1/employer/campaigns") }

    var body: some View {
        EmployerGate {
            Screen("แคมเปญ", refresh: { await list.load() }) {
                Load(list) { page in
                    if page.items.isEmpty {
                        Card {
                            EmptyNote(.megaphone, "ยังไม่มีแคมเปญ", "เหมาะกับงานที่ใช้ครีเอเตอร์ตั้งแต่ 2 คนขึ้นไป ถ้าจ้างคนเดียว ลงประกาศงานหรือจ้างจากหน้าโปรไฟล์จะเร็วกว่า", button: "สร้างแคมเปญแรก") { Router.shared.go(.campaignNew(pack: nil)) }
                        }
                    } else {
                        Text("เขียนบรีฟครั้งเดียว จ้างครีเอเตอร์หลายคน แล้วตามสถานะทุกคนในหน้าเดียว").font(.app(.small)).foregroundStyle(.n700).padding(.horizontal, 4)
                        group("กำลังเดินอยู่", page.items.filter { $0.status != "completed" })
                        group("จบแล้ว", page.items.filter { $0.status == "completed" })
                    }
                } skeleton: { Card { RowSkeleton() } }
            } trailing: { RoundButton("plus", "สร้างแคมเปญ", ink: true) { Router.shared.go(.campaignNew(pack: nil)) } }
        }
    }

    @ViewBuilder private func group(_ title: String, _ items: [Campaign]) -> some View {
        if !items.isEmpty {
            Card {
                CardHead("\(title) \(items.count)")
                Rows(items) { CampaignLine(campaign: $0) }.padding(.vertical, -6)
            }
        }
    }
}

/// One campaign in a list: what it is, and how many of the people wanted are hired.
struct CampaignLine: View {
    let campaign: Campaign
    var body: some View {
        let c = campaign, hired = c.hiredCount ?? 0
        Button { Router.shared.go(.campaign(c.id)) } label: {
            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(c.title).font(.app(.body, .medium)).foregroundStyle(.ink)
                    FactLine(Labels.campaignGoals[c.goal], c.pay)
                }
                HStack(alignment: .firstTextBaseline) {
                    HStack(spacing: 5) { Text("จ้างแล้ว"); Text("\(Int(hired))/\(Int(c.creatorsWanted))").fontWeight(.semibold).foregroundStyle(.ink) }
                    Spacer()
                    Text("ในรายชื่อ \(Int(c.memberCount ?? 0))")
                }
                .font(.app(.small)).monospacedDigit().foregroundStyle(.ink2)
                Meter(hired / max(1, c.creatorsWanted), height: 8)
            }
            .multilineTextAlignment(.leading).padding(.vertical, 13).frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
        }
        .buttonStyle(RowPress())
    }
}

extension Campaign {
    var pay: String { budgetPerCreator > 0 ? "\(Fmt.baht(budgetPerCreator)) ต่อคน" : "แลกสินค้า" }
    var ended: Bool { status == "completed" }
}
