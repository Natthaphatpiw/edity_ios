import SwiftUI

/// The employer describes the work and Edity proposes up to five creators. Stands on a card its screen draws.
struct BriefBox: View {
    /// on the find screen the brief of the last answer stays in the box
    var remembers = false
    @State private var r = MatchRequest()
    @State private var budget = 0.0
    @State private var more = false
    @State private var trouble: String?
    @State private var limit: String?
    @State private var busy = false
    @State private var plans = EmployerPlans.shared
    @State private var session = Session.shared
    @FocusState private var typing: Bool

    private var picked: Int { [r.category != nil, r.platform != nil, budget > 0, r.followerMin != nil, r.dealType != nil].count { $0 } }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            TextInput("เล่าว่าขายอะไร ขายให้ใคร และอยากได้คลิปแบบไหน", text: $r.brief, prompt: "เช่น ขายสบู่สมุนไพรทำมือ ลูกค้าเป็นคนผิวแพ้ง่ายอายุ 25-40 อยากได้คลิปรีวิวใช้จริง พูดตรง ๆ ลง TikTok งบคนละไม่เกิน 3,000 บาท", error: trouble, lines: 4...9, limit: MatchLimits.briefMax)
                .focused($typing).disabled(busy)
                .onChange(of: r.brief) { trouble = nil }
            if !busy {
                ScrollView(.horizontal) {
                    HStack(spacing: 8) { ForEach(MatchLimits.examples, id: \.0) { name, text in Chip(name, on: r.brief == text) { r.brief = text; trouble = nil } } }.padding(.horizontal, Metrics.cardPadding)
                }
                .scrollIndicators(.hidden).padding(.horizontal, -Metrics.cardPadding).accessibilityLabel("ลองจากตัวอย่าง")
            }
            Button { more = true } label: {
                HStack(spacing: 8) {
                    Duo(.sliders, 20)
                    Text("ตั้งเงื่อนไขเพิ่ม").font(.app(.label, .medium)).foregroundStyle(.ink)
                    if picked > 0 { Text("\(picked)").font(.app(.tiny, .semibold)).foregroundStyle(.white).frame(width: 22, height: 22).background(.ink, in: .circle) }
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(.n400)
                }
                .frame(minHeight: 44).contentShape(.rect)
            }
            .buttonStyle(RowPress()).disabled(busy).accessibilityValue(picked > 0 ? "ตั้งไว้ \(picked) ข้อ" : "")
            if let limit { PlanLimitNote(message: limit, lifted: { self.limit = nil }) }
            Button { find() } label: {
                HStack(spacing: 10) { if busy { ProgressView().tint(.white) }; Text(busy ? "กำลังหา" : "หาครีเอเตอร์จากบรีฟนี้") }
            }
            .buttonStyle(.inkLarge).allowsHitTesting(!busy)
            Text(busy ? "กำลังอ่านบรีฟและโปรไฟล์ครีเอเตอร์ ใช้เวลาราว 10 วินาที" : cost).font(.app(.small)).foregroundStyle(.ink2)
        }
        .sheet(isPresented: $more) { MatchConditions(request: $r, budget: $budget) }
        .task {
            if remembers, r.brief.isEmpty, let last = MatchStore.shared.last { r = last.request; budget = last.request.budgetMax ?? 0 }
            await plans.load()
        }
    }

    private var cost: String {
        var s = ""
        if let p = plans.state, p.current.aiMatchesPerMonth >= 0 { s = "เดือนนี้ใช้ไป \(Int(min(p.matchesThisMonth, p.current.aiMatchesPerMonth))) จาก \(Int(p.current.aiMatchesPerMonth)) ครั้ง " }
        if session.freeAI { return s + "บัญชีทดลองใช้ฟรี หาครีเอเตอร์ด้วย AI ได้โดยไม่ตัดเครดิต" }
        return s + "ใช้ประมาณ 2 เครดิตต่อครั้ง" + (session.user.map { " ตอนนี้คุณมี \(Fmt.number($0.credits)) เครดิต" } ?? "") + " ถ้าเครดิตไม่พอ Edity ยังจัดอันดับให้จากข้อมูลในโปรไฟล์ แต่ AI จะไม่ได้อ่านบรีฟ"
    }

    private func find() {
        guard !busy else { return }
        var q = r
        q.brief = r.brief.trimmingCharacters(in: .whitespacesAndNewlines)
        q.budgetMax = budget > 0 ? budget : nil
        guard q.brief.count >= MatchLimits.briefMin else {
            trouble = q.brief.isEmpty ? "ยังไม่ได้เล่างาน บอกว่าขายอะไร ขายให้ใคร และอยากได้คลิปแบบไหน อย่างน้อย \(MatchLimits.briefMin) ตัวอักษร" : "เล่าเพิ่มอีกนิด อย่างน้อย \(MatchLimits.briefMin) ตัวอักษร ตอนนี้มี \(q.brief.count) ตัว"
            typing = true
            return
        }
        typing = false
        busy = true; limit = nil
        Task {
            defer { busy = false }
            do {
                try await MatchStore.shared.find(q)
                Haptic.done()
                Router.shared.go(.employerMatch)
            } catch {
                if error.api?.needsPlan == true { limit = error.thai } else if error.api?.needsSignIn == true { Problem.show(error) } else { trouble = error.thai }
            }
            await Session.shared.refresh()
            await plans.load()
        }
    }
}

private struct MatchConditions: View {
    @Binding var request: MatchRequest
    @Binding var budget: Double
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Panel("ตั้งเงื่อนไขเพิ่ม", "ไม่บังคับ") {
            MenuInput("หมวดสินค้า", anyOr("ไม่กำหนด", Labels.marketCategories), value: text(\.category))
            MenuInput("ช่องทางที่อยากให้ลง", anyOr("ไม่กำหนด", Labels.platforms), value: text(\.platform))
            NumberInput("งบต่อครีเอเตอร์ 1 คน", value: $budget, unit: "บาท", help: "เว้นว่างไว้ถ้าไม่กำหนด")
            MenuInput("ผู้ติดตามขั้นต่ำ", MatchLimits.followers, value: Binding { request.followerMin.map { String(Int($0)) } ?? "" } set: { request.followerMin = Double($0) })
            MenuInput("รูปแบบค่าตอบแทน", anyOr("ไม่กำหนด", Labels.dealTypes), value: text(\.dealType))
            Button("ใช้เงื่อนไขนี้") { dismiss() }.buttonStyle(.inkLarge)
            Button("ล้างเงื่อนไข") { budget = 0; request = MatchRequest(brief: request.brief) }.buttonStyle(.lineLarge)
        }
    }

    private func text<T: LooseText>(_ key: WritableKeyPath<MatchRequest, T?>) -> Binding<String> {
        Binding { request[keyPath: key]?.rawValue ?? "" } set: { request[keyPath: key] = $0.isEmpty ? nil : T(rawValue: $0) }
    }
}
