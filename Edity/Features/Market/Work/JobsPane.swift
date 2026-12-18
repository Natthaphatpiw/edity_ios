import SwiftUI

/// Job posts with the filters of the website, kept while the person looks at another tab.
@MainActor @Observable
final class JobBoard {
    struct Mine: Decodable { var offered: [Offer] }
    struct Offer: Decodable, Identifiable {
        let proposal: Proposal, job: JobPost
        var id: String { proposal.id }
        private enum Keys: CodingKey { case job }
        init(from d: Decoder) throws { proposal = try Proposal(from: d); job = try d.container(keyedBy: Keys.self).decode(JobPost.self, forKey: .job) }
    }

    var q = ""
    var platform = ""
    var category = ""
    let list = Pages<Paged<JobPost>>("/v1/market/jobs")
    private(set) var offered: [Offer] = []
    /// answered from the feed, before the server's list of offers is read again
    private var answered: Set<String> = []

    struct Key: Hashable { let q, platform, category: String }
    var key: Key { Key(q: q.trimmingCharacters(in: .whitespaces), platform: platform, category: category) }
    var filtered: Bool { key != Key(q: "", platform: "", category: "") }
    func clear() { q = ""; platform = ""; category = "" }

    func look() async {
        let k = key
        list.ask(["q": k.q, "platform": k.platform, "category": k.category])
        await list.load()
    }
    func reload() async { async let a: Void = look(); async let b: Void = readMine(); _ = await (a, b) }
    func has(_ j: JobPost) -> Bool { j.applied == true || answered.contains(j.id) || offered.contains { $0.job.id == j.id } }
    func sent(_ j: JobPost) async { withAnimation(.move) { _ = answered.insert(j.id) }; await readMine() }
    func forget() { answered = []; offered = [] }
    func readMine() async { offered = Session.shared.signedIn ? ((try? await API.get("/v1/market/jobs/mine") as Mine)?.offered ?? offered) : [] }
}

struct JobsPane: View {
    @Bindable var board: JobBoard
    @State private var session = Session.shared
    @State private var showOffers = false

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.gap) {
            AskForCreators()
            ChipRow {
                PlatformMenu(value: $board.platform)
                Chip("ทุกหมวด", on: board.category.isEmpty) { board.category = "" }
                ForEach(Labels.marketCategories.items) { c in Chip(shortCategory(c.label), on: board.category == c.id) { board.category = board.category == c.id ? "" : c.id } }
            }
            if !board.offered.isEmpty { offersRow }
            Load(board.list) { page in
                if page.items.isEmpty {
                    EmptyNote(.megaphone, "ยังไม่มีประกาศที่ตรงเงื่อนไข", "ลองเลือกทุกหมวดหรือทุกช่องทาง ประกาศใหม่จะขึ้นที่หน้านี้", button: board.filtered ? "ล้างตัวกรอง" : nil) { board.clear() }
                } else {
                    HowMany(board.list.total, "ประกาศ")
                    LazyVStack(spacing: Metrics.gap) { ForEach(page.items) { j in JobCard(job: j, applied: board.has(j)) { await board.look() } onSent: { await board.sent(j) } } }.scrollTargetLayout()
                    MoreRows(board.list)
                }
            } skeleton: { PostBones() }
        }
        // an offer may have been sent from the job's own page
        .onAppear { Task { await board.readMine() } }
        .onChange(of: session.user?.id) { board.forget(); Task { await board.readMine(); if board.list.value != nil { await board.look() } } }
        .task(id: board.key) {
            // the first reading is the Load's own; typing waits for a pause
            guard board.list.value != nil else { return }
            try? await Task.sleep(for: .milliseconds(280))
            if !Task.isCancelled { await board.look() }
        }
        .sheet(isPresented: $showOffers) { MyOffersPanel(offers: board.offered) }
    }

    private var offersRow: some View {
        let won = board.offered.filter { $0.proposal.status == "accepted" }.count
        return Card(padding: 14) {
            Row(.deal, "ข้อเสนอที่คุณยื่นไว้", sub: won > 0 ? "\(board.offered.count) งาน แบรนด์รับแล้ว \(won)" : "\(board.offered.count) งาน รอแบรนด์ตัดสินใจ", action: { showOffers = true }).padding(.vertical, -8)
        }
    }
}

/// Where a post starts, in the place people look for it: a line to write in.
private struct AskForCreators: View {
    @State private var session = Session.shared
    var body: some View {
        Button { Router.shared.needAccount { Router.shared.go(.jobNew) } } label: {
            HStack(spacing: 12) {
                if let u = session.user { Avatar(u.name, image: u.image, size: 40) }
                Text("กำลังหาครีเอเตอร์แบบไหน").font(.app(.body)).foregroundStyle(.ink2).multilineTextAlignment(.leading).padding(.horizontal, 16).padding(.vertical, 8).frame(maxWidth: .infinity, minHeight: Metrics.touch, alignment: .leading).background(.n100, in: .rect(cornerRadius: 22, style: .continuous))
            }
            .padding(14).cardSurface()
        }
        .buttonStyle(Press()).accessibilityLabel("ลงประกาศงาน").accessibilityHint("กำลังหาครีเอเตอร์แบบไหน")
    }
}

/// posts on their way, in the shape they come in
private struct PostBones: View {
    var body: some View {
        VStack(spacing: Metrics.gap) {
            ForEach(0..<3, id: \.self) { _ in
                Card(spacing: 14) {
                    HStack(spacing: 12) { Bone(width: 44, height: 44, radius: 22); VStack(alignment: .leading, spacing: 8) { Bone(width: 150); Bone(width: 90, height: 12) } }
                    Bone(width: 240, height: 20)
                    VStack(alignment: .leading, spacing: 8) { Bone(); Bone(width: 200) }
                    Bone(height: 110, radius: Metrics.innerRadius)
                }
            }
        }
        .accessibilityElement(children: .ignore).accessibilityLabel("กำลังโหลดประกาศ")
    }
}

/// every channel, or one, in a menu that looks like a chip
struct PlatformMenu: View {
    @Binding var value: String
    var body: some View {
        Menu {
            Picker("ช่องทางที่ลง", selection: $value) { Text("ทุกช่องทาง").tag(""); ForEach(Labels.platforms.items) { Text($0.label).tag($0.id) } }
        } label: { MenuChip(title: value.isEmpty ? "ทุกช่องทาง" : Labels.platforms[value], on: !value.isEmpty) }
        .accessibilityLabel("ช่องทางที่ลง")
    }
}

struct MenuChip: View {
    let title: String
    let on: Bool
    var body: some View {
        HStack(spacing: 6) { Text(title).font(.app(.small, on ? .medium : .regular)).lineLimit(1); Image(systemName: "chevron.down").font(.system(size: 11, weight: .bold)) }
            .foregroundStyle(on ? .white : .n700).padding(.horizontal, 16).frame(minHeight: Metrics.touch).background(on ? Color.ink : .white, in: .capsule).lift()
    }
}

struct CardBones: View {
    var count = 3
    var height: CGFloat = 190
    var body: some View { CardGrid { ForEach(0..<count, id: \.self) { _ in Bone(height: height, radius: Metrics.cardRadius) } } }
}

private struct MyOffersPanel: View {
    let offers: [JobBoard.Offer]
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Panel("ข้อเสนอที่คุณยื่นไว้") {
            Rows(offers) { o in
                Row(o.job.title, sub: "\(o.job.brandName) เสนอ \(Fmt.baht(o.proposal.price)) ส่งใน \(Int(o.proposal.days)) วัน", action: { dismiss(); Router.shared.go(.job(o.job.id)) }) { Avatar(o.job.brandName) } trailing: {
                    if o.proposal.status == "accepted" { Tag("แบรนด์รับแล้ว", .good) } else if !o.job.isOpen { Tag("ปิดรับแล้ว") } else { Tag("รอแบรนด์", .sky) }
                }
            }
        }
    }
}
