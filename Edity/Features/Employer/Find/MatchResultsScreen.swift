import SwiftUI

/// The answer to a brief: up to five creators, why each one fits, and what to check before hiring.
struct MatchResultsScreen: View {
    @State private var store = MatchStore.shared
    @State private var inviting = false
    private var router: Router { .shared }

    var body: some View {
        EmployerGate {
            Screen("ผลการหาจากบรีฟ") {
                if let k = store.last { answer(k) }
                else { Card { EmptyNote(.search, "ยังไม่มีผลจากบรีฟ", "เล่างานให้ AI ช่วยเลือกคนที่เข้ากับสินค้า", button: "ให้ AI ช่วยหา") { editBrief() } } }
            } trailing: {
                if store.last != nil { RoundButton("trash", "ล้างผลนี้") { store.clear(); router.back() } }
            } bottom: {
                if let k = store.last, !k.answer.results.isEmpty { Button("ชวนหลายคนพร้อมกัน") { inviting = true }.buttonStyle(.inkLarge) }
            }
            .task { await SavedCreators.shared.sync(store.last?.answer.results.map(\.creator) ?? []) }
            .sheet(isPresented: $inviting) { InviteManySheet(creators: store.last?.answer.results.map(\.creator) ?? []) }
        }
    }

    @ViewBuilder private func answer(_ k: MatchStore.Kept) -> some View {
        let a = k.answer
        if a.results.isEmpty {
            Card {
                if a.considered == 0 {
                    EmptyNote(.users, "ยังไม่มีครีเอเตอร์ที่เปิดโปรไฟล์ให้เทียบ", "ครีเอเตอร์กำลังทยอยเปิดโปรไฟล์ ระหว่างนี้ลงประกาศงานไว้ได้ คนที่สนใจจะยื่นข้อเสนอเข้ามาเอง ครั้งนี้ไม่ได้ใช้เครดิต", button: "ลงประกาศงาน") { router.go(.jobNew) }
                } else {
                    EmptyNote(.search, "ไม่พบคนที่เข้ากับบรีฟนี้", "เทียบจากครีเอเตอร์ \(Fmt.number(a.considered)) คนแล้วยังไม่มีใครตรง ลองเล่าบรีฟให้กว้างขึ้น เอาเงื่อนไขออกบางข้อ หรือเลือกดูเองจากรายชื่อ", button: "แก้บรีฟ") { editBrief() }
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 6) {
                Text("ครีเอเตอร์ที่เข้ากับบรีฟนี้ \(a.results.count) คน").font(.app(.title, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                if let s = a.summary, !s.isEmpty { Text("Edity เข้าใจว่า \(s.replacing(/^Edity\s*เข้าใจว่า\s*/, with: ""))").font(.app(.body)).foregroundStyle(.n700) }
                Text("เทียบจากครีเอเตอร์ที่เปิดโปรไฟล์อยู่ \(Fmt.number(a.considered)) คน คะแนนบอกว่าเข้ากับบรีฟนี้แค่ไหน ไม่ได้บอกว่าใครเก่งกว่า").font(.app(.small)).foregroundStyle(.n700)
            }
            .padding(.horizontal, 4)
            if a.by == "rules" { rules(k) }
            ForEach(Array(a.results.enumerated()), id: \.element.creator.id) { i, r in MatchCard(result: r, rank: i + 1, budget: k.request.budgetMax) }
            CreatorFactsHelp().padding(.horizontal, 4)
            VStack(alignment: .leading, spacing: 4) {
                Text("ยังไม่ใช่คนที่มองหา แก้บรีฟแล้วหาอีกครั้ง หรือเลือกดูเองจากรายชื่อ").font(.app(.small)).foregroundStyle(.ink2)
                TextLink("แก้บรีฟ") { editBrief() }
            }
            .padding(.horizontal, 4)
        }
    }

    /// the AI did not read the brief: why, and what to do about it
    private func rules(_ k: MatchStore.Kept) -> some View {
        let order = "อันดับนี้จึงเรียงจากข้อมูลในโปรไฟล์เท่านั้น คือหมวด ช่องทาง ผู้ติดตาม และราคา"
        let why = switch k.answer.fallback {
        case "credits": "เครดิตไม่พอให้ AI อ่านบรีฟ \(order) เติมเครดิตแล้วกดหาอีกครั้งเพื่อให้ AI อ่านบรีฟ"
        case "unavailable": "ตอนนี้ AI ใช้ไม่ได้ \(order) ลองกดหาอีกครั้งในอีกสักครู่"
        default: "อันดับนี้เรียงจากข้อมูลในโปรไฟล์เท่านั้น คือหมวด ช่องทาง ผู้ติดตาม และราคา AI ไม่ได้อ่านบรีฟ"
        }
        return VStack(alignment: .leading, spacing: 2) {
            Note(why + (k.request.category == nil ? " ถ้าอยากได้อันดับที่ตรงขึ้นตอนนี้ เลือกหมวดสินค้าใน “ตั้งเงื่อนไขเพิ่ม” แล้วกดหาอีกครั้ง" : ""), .warn)
            if k.answer.fallback == "credits" { TextLink("ดูเครดิตและวิธีเติม") { router.go(.credits) }.padding(.horizontal, 4) }
        }
    }

    private func editBrief() {
        let p = router.paths[router.place] ?? []
        if p.dropLast().last == .employerFind { router.back() } else { router.go(.employerFind) }
    }
}

private struct MatchCard: View {
    let result: MatchResult
    let rank: Int
    let budget: Double?

    var body: some View {
        let c = result.creator, score = min(100, max(0, result.score.rounded()))
        let checks = Array(((result.caution.map { $0.isEmpty ? [] : [$0] } ?? []) + c.checks(budget: budget)).prefix(3))
        Card {
            HStack(alignment: .top, spacing: 12) {
                Text("\(rank)").font(.app(.title, .semibold)).monospacedDigit().foregroundStyle(.ink).frame(minWidth: 22, alignment: .leading).accessibilityLabel("อันดับ \(rank)")
                Avatar(c.name, image: c.avatar)
                VStack(alignment: .leading, spacing: 3) {
                    PersonName(c.name, verified: c.verified, demo: c.demo)
                    Text(c.tagline.isEmpty ? "@\(c.handle)" : c.tagline).font(.app(.small)).foregroundStyle(.ink2).lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            CreatorFactTags(creator: c)
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 6) { Text("\(Int(score))").font(.app(.title, .semibold)).foregroundStyle(.ink); Text("/ 100 เข้ากับบรีฟ").font(.app(.small)).foregroundStyle(.ink2) }.monospacedDigit()
                Meter(score / 100, height: 8)
            }
            .accessibilityElement(children: .ignore).accessibilityLabel("เข้ากับบรีฟ \(Int(score)) จาก 100")
            if !result.reasons.isEmpty { Points(result.reasons) }
            if !checks.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    Text("ควรเช็กก่อนจ้าง").font(.app(.small, .medium)).foregroundStyle(.ink)
                    Points(checks, step: .small)
                }
                .plate()
            }
            Flow(spacing: 12) {
                if let top = c.platforms.top {
                    HStack(spacing: 5) { PlatformMark(top.platform, 16); Text("ผู้ติดตาม"); Text(Fmt.count(top.followers)).fontWeight(.medium).foregroundStyle(.ink) }
                    if top.avgViews > 0 { Text("ยอดดูเฉลี่ย \(Fmt.count(top.avgViews))") }
                }
                Text(c.rateFrom > 0 ? "เริ่มต้น \(Fmt.baht(c.rateFrom))" : "ยังไม่ระบุราคา").foregroundStyle(.ink)
                Text(Labels.availability[c.availability])
                Rating(c.rating, c.reviewCount)
            }
            .font(.app(.small)).monospacedDigit().foregroundStyle(.ink2)
            Flow(spacing: 8) {
                Button("ดูโปรไฟล์") { Router.shared.go(.creator(c.handle)) }.buttonStyle(.lineSmall)
                SaveButton(creator: c)
            }
        }
    }
}
