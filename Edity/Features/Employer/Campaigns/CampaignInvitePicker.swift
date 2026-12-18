import SwiftUI

/// Picks several creators (search, the saved list, or the last answer of the AI) and invites them together.
struct CampaignInvitePicker: View {
    let campaign: Campaign
    let members: [CampaignMember]
    let invited: (String) -> Void

    private enum Source: Hashable { case search, saved, match }
    private struct Ask: Equatable { var source: Source; var words: String; var category: String }
    private struct Answer: Decodable { var invited: Double }
    /// the server takes this many in one go
    private static let most = 50

    @State private var source = Source.search
    @State private var words = ""
    @State private var category: String
    @State private var picked: [CreatorCard] = []
    @State private var note = ""
    @State private var limit: String?
    @State private var list: Pages<Paged<CreatorCard>>
    @Environment(\.dismiss) private var dismiss

    init(campaign: Campaign, members: [CampaignMember], invited: @escaping (String) -> Void) {
        self.campaign = campaign; self.members = members; self.invited = invited
        _category = State(initialValue: campaign.category.rawValue)
        // the question carries where to look, so one list serves all three
        _list = State(initialValue: Pages { query in
            switch query["from"] ?? nil {
            case "match": return Paged(MatchStore.shared.last?.answer.results.map(\.creator) ?? [])
            case "saved": return try await API.get("/v1/employer/saved")
            default: return try await API.get("/v1/market/creators", query)
            }
        })
    }

    private var ask: Ask { Ask(source: source, words: source == .search ? words.trimmingCharacters(in: .whitespaces) : "", category: source == .search ? category : "") }
    private var matched: [CreatorCard] { MatchStore.shared.last?.answer.results.map(\.creator) ?? [] }

    var body: some View {
        NavigationStack {
            Screen("ชวนครีเอเตอร์", closes: true, refresh: { await list.load() }) {
                Text("เลือกได้หลายคนแล้วชวนพร้อมกัน ยังไม่เสียเงินจนกว่าจะกดจ้าง").font(.app(.small)).foregroundStyle(.n700).padding(.horizontal, 4)
                ChipRow {
                    Chip("ค้นหา", on: source == .search) { source = .search }
                    Chip("ที่เก็บไว้", on: source == .saved) { source = .saved }
                    if !matched.isEmpty { Chip("ผล AI Match ล่าสุด", on: source == .match) { source = .match } }
                }
                if source == .search {
                    SearchField(text: $words, prompt: "ชื่อ หรือสิ่งที่ทำ เช่น สกินแคร์")
                    MenuInput("หมวด", anyOr("ทุกหมวด", Labels.marketCategories), value: $category)
                }
                people
                TextInput("ข้อความถึงครีเอเตอร์", text: $note, prompt: "เช่น ชอบคลิปรีวิวครัวของคุณมาก", help: "ไม่บังคับ ส่งไปพร้อมบรีฟและค่าจ้างของแคมเปญ", lines: 1...4, limit: 300)
                if picked.contains(where: \.demo) { Text("ครีเอเตอร์ตัวอย่างตอบรับทันที มีไว้ให้ซ้อมใช้ระบบ ไม่มีเงินจริง").font(.app(.small)).foregroundStyle(.ink2).padding(.horizontal, 4) }
            } bottom: {
                ActionButton(picked.isEmpty ? "ชวน" : "ชวน \(picked.count) คน", busy: "กำลังชวน") { try await send() }.disabled(picked.isEmpty)
            }
        }
        .presentationDragIndicator(.visible)
        .inSheet()
        .planLimit($limit) { dismiss() }
        .task(id: ask) {
            let a = ask
            if list.value != nil, a.source == .search { try? await Task.sleep(for: .milliseconds(350)); guard !Task.isCancelled else { return } }
            switch a.source {
            case .match: list.ask(["from": "match"])
            case .saved: list.ask(["from": "saved"])
            case .search: list.ask(["open": "1", "q": a.words, "category": a.category])
            }
            await list.load()
        }
        .onChange(of: source) { list.reset() }
    }

    @ViewBuilder private var people: some View {
        Card(padding: 0) {
            Group {
                if let items = list.value?.items {
                    if items.isEmpty { EmptyNote(source == .saved ? .star : .search, source == .saved ? "ยังไม่ได้เก็บใครไว้" : "ไม่พบครีเอเตอร์ที่รับงานอยู่ตามที่ค้น", source == .saved ? nil : "ลองเปลี่ยนคำหรือเลือกทุกหมวด") }
                    else { HowMany(list.total, "คน").padding(.horizontal, -4).padding(.top, 10); Rows(items) { row($0) }; MoreRows(list, taps: true) }
                } else if case .failed(let t) = list.phase { Trouble(text: t) { Task { await list.load() } } }
                else { RowSkeleton().accessibilityElement(children: .ignore).accessibilityLabel("กำลังโหลด") }
            }
            .padding(.horizontal, Metrics.cardPadding).padding(.vertical, 4)
        }
    }

    private func row(_ c: CreatorCard) -> some View {
        let there = members.contains { $0.creatorId == c.id }, on = picked.contains { $0.id == c.id }
        let facts = [c.platforms.top.map { "ผู้ติดตาม \(Fmt.count($0.followers))" }, c.score.map { "คะแนนบน Edity \(Int($0))" }, c.boosted == true ? "โปรโมต" : nil, c.tagline].compactMap { $0 }.filter { !$0.isEmpty }
        return Button {
            Haptic.pick()
            if on { picked.removeAll { $0.id == c.id } } else if picked.count < Self.most { picked.append(c) }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: on || there ? "checkmark.circle.fill" : "circle").font(.system(size: 24)).foregroundStyle(on ? .ink : .muted).accessibilityHidden(true)
                Avatar(c.name, image: c.avatar, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    PersonName(c.name, verified: c.verified, demo: c.demo)
                    Text(there ? "อยู่ในแคมเปญนี้แล้ว" : facts.joined(separator: ", ")).font(.app(.small)).foregroundStyle(.ink2).lineLimit(2)
                    if !there, c.rateFrom > 0 { Text("เริ่ม \(Fmt.baht(c.rateFrom))").font(.app(.small)).foregroundStyle(.ink2).monospacedDigit() }
                }
                .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 11).frame(minHeight: 60).contentShape(.rect)
        }
        .buttonStyle(RowPress()).disabled(there || (!on && picked.count >= Self.most)).opacity(there ? 0.6 : 1)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func send() async throws {
        do {
            let body: JSONValue = ["creatorIds": .list(picked.map { .string($0.id) }), "note": .string(note.trimmingCharacters(in: .whitespacesAndNewlines))]
            let r: Answer = try await API.send("POST", "/v1/employer/campaigns/\(campaign.id)/invite", body)
            let missed = picked.count - Int(r.invited)
            dismiss()
            invited("ชวนแล้ว \(Int(r.invited)) คน" + (missed > 0 ? " อีก \(missed) คนชวนไม่ได้ เพราะอยู่ในแคมเปญแล้วหรือปิดโปรไฟล์ไป" : ""))
        } catch where error.api?.needsPlan == true { limit = error.thai }
    }
}
