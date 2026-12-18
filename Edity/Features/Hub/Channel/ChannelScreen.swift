import SwiftUI

/// The numbers of the creator's own TikTok: typed in, or read from TikTok once it is connected. Only the creator sees them;
/// nothing here goes to the profile, the media kit or a ranking.
struct ChannelScreen: View {
    @State private var stats = Loader<ChannelStats> { try await API.get("/v1/hub/channel") }
    /// days and clips that are on their way out
    @State private var gone: Set<String> = []
    @State private var draft = ChannelNumbersDraft()
    @State private var sheet: Opened?

    private enum Opened: Identifiable {
        case numbers, clip(ChannelClip?), forget
        var id: String { switch self { case .numbers: "numbers"; case .clip(let c): "clip-\(c?.id ?? "")"; case .forget: "forget" } }
    }

    var body: some View {
        Screen("สถิติช่อง TikTok", refresh: { await Undo.shared.settle(); await stats.load() }) {
            Load(stats) { s in
                if s.source == "none" { start(s) } else {
                    let days = s.days.filter { !gone.contains($0.day) }
                    latest(s, days)
                    ChannelHistory(days: days, delete: s.source == "manual" ? { d in take(d.day, "ลบตัวเลขวันที่ \(Fmt.thai(d.day)) แล้ว", "/v1/hub/channel/days/\(d.day)") } : nil)
                    ChannelClips(clips: s.clips.filter { !gone.contains($0.id) }, typed: s.source == "manual", add: { open(.clip(nil)) }, edit: { open(.clip($0)) }, delete: takeOut)
                }
            }
        } bottom: {
            if let s = stats.value {
                if s.source == "none" { ActionButton("บันทึกตัวเลขวันนี้", busy: "กำลังบันทึก") { draft.tried = true; took(try await draft.send()) } }
                else if s.source == "manual" { Button(s.days.last { !gone.contains($0.day) }?.day == ChannelNumbers.today() ? "แก้ตัวเลขวันนี้" : "ใส่ตัวเลขวันนี้") { open(.numbers) }.buttonStyle(.inkLarge) }
                else if s.expired == true { ActionButton("เชื่อม TikTok ใหม่") { took(try await ChannelLink.connect()) } }
            }
        }
        .sheet(item: $sheet) { o in
            switch o {
            case .numbers: ChannelNumbersSheet(draft: ChannelNumbersDraft(stats.value)) { took($0) }
            case .clip(let c): ChannelClipForm(clip: c, saved: { took($0) }, delete: takeOut)
            case .forget: forget
            }
        }
        .onChange(of: stats.value?.source) { draft = ChannelNumbersDraft(stats.value) }
        .settlesUndo()
    }

    /// A deletion that waits goes out first: the form may be about the same day or link. Saving waits for its answer.
    private func open(_ o: Opened) { Undo.shared.now(); sheet = o }
    private func took(_ s: ChannelStats) { withAnimation(.move) { stats.set(s) }; Haptic.done() }

    // MARK: nothing given yet

    @ViewBuilder private func start(_ s: ChannelStats) -> some View {
        Card(spacing: 18) {
            CardHead("เริ่มจากตัวเลขวันนี้", sub: "เปิดหน้าโปรไฟล์ TikTok ของคุณ แล้วใส่ตัวเลขที่เห็น กลับมาใส่สัปดาห์ละครั้ง กราฟจะค่อย ๆ ขึ้นเอง")
            ChannelNumbersFields(draft: $draft)
        }
        if s.canConnect {
            Card {
                CardHead("หรือให้ TikTok ส่งตัวเลขมาเอง", sub: "อนุญาตครั้งเดียว Edity อ่านยอดของช่องและคลิปล่าสุดวันละครั้ง โพสต์แทนคุณไม่ได้")
                ActionButton("เชื่อม TikTok", style: .line) { took(try await ChannelLink.connect()) }
            }
        }
        Text("คุณเห็นหน้านี้คนเดียว").font(.app(.small)).foregroundStyle(.ink2).padding(.horizontal, 6)
    }

    // MARK: the newest numbers

    private func latest(_ s: ChannelStats, _ days: [ChannelDay]) -> some View {
        Card(spacing: 14) {
            if s.expired == true { Note("TikTok หยุดส่งตัวเลขมาแล้ว เชื่อมใหม่เพื่ออ่านต่อ ตัวเลขเดิมยังอยู่ครบ", .bad) }
            if let h = s.handle, let u = s.url.flatMap(URL.init(string:)) {
                Link(destination: u) {
                    HStack(spacing: 8) {
                        PlatformMark(.tiktok, 20)
                        Text("@\(h)").font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(1)
                        Image(systemName: "arrow.up.right").font(.fixed(12, .semibold)).foregroundStyle(.ink2)
                    }
                    .frame(minHeight: Metrics.touch).contentShape(.rect)
                }
                .accessibilityLabel("เปิดช่อง @\(h) ใน TikTok").padding(.vertical, -8)
            }
            number(.followers, days, .title)
            let more = [ChannelMetric.likes, .videos].filter { m in days.contains { m.of($0) != nil } }
            if !more.isEmpty { Beside(alignment: .top, spacing: 16) { ForEach(more) { number($0, days, .heading).frame(maxWidth: .infinity, alignment: .leading) } } }
            if let d = days.last { Text(s.source == "tiktok" && s.syncedAt != nil ? "อ่านจาก TikTok เมื่อ \(Fmt.thai(s.syncedAt, time: true))" : "ตัวเลขของวันที่ \(Fmt.thai(d.day))").font(.app(.small)).foregroundStyle(.ink2) }
            if s.source == "tiktok", s.expired != true { ActionButton("อ่านใหม่ตอนนี้", busy: "กำลังอ่าน", style: .line, ticks: true) { let now: ChannelStats = try await API.send("POST", "/v1/hub/channel/refresh"); withAnimation(.move) { stats.set(now) } } }
            if s.source == "manual", s.canConnect { ActionButton("ให้ TikTok ส่งตัวเลขมาเอง", style: .line) { took(try await ChannelLink.connect()) } }
            Hairline()
            TextLink(s.source == "manual" ? "ลบสถิติทั้งหมด" : "ยกเลิกการเชื่อม TikTok", quiet: true) { open(.forget) }
        }
    }

    @ViewBuilder private func number(_ m: ChannelMetric, _ days: [ChannelDay], _ step: TypeStep) -> some View {
        let points = ChannelNumbers.series(days, m)
        if let now = points.last {
            VStack(alignment: .leading, spacing: 0) {
                Text(m.title).font(.app(.small)).foregroundStyle(.ink2)
                Text(Fmt.number(now.value)).oneLine().font(.app(step, .semibold)).monospacedDigit().foregroundStyle(.ink).contentTransition(.numericText(value: now.value))
                if let c = ChannelNumbers.change(points) { Text(c.text).font(.app(.small)).monospacedDigit().foregroundStyle(c.up ? .good : .ink2) }
            }
            .accessibilityElement(children: .combine)
        }
    }

    // MARK: taking away

    private func takeOut(_ c: ChannelClip) { take(c.id, "ลบ “\(c.title)” แล้ว", "/v1/hub/channel/clips/\(c.id.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? c.id)") }
    private func take(_ key: String, _ text: String, _ path: String) {
        Undo.shared.offer(text) { gone.remove(key) } send: {
            do { let s: ChannelStats = try await API.send("DELETE", path); stats.set(s) } catch { Problem.show(error) }
            // gone from the account now, or still there: the list says which, and the same link may come back
            withAnimation(.move) { _ = gone.remove(key) }
        }
        withAnimation(.move) { _ = gone.insert(key) }
    }

    private var forget: some View {
        let typed = stats.value?.source == "manual"
        return AskPanel(title: typed ? "ลบสถิติทั้งหมด" : "ยกเลิกการเชื่อม TikTok",
                        text: typed ? "ตัวเลขทุกวันและทุกคลิปในหน้านี้จะถูกลบ เอากลับมาไม่ได้" : "Edity จะเลิกอ่านช่องของคุณ และลบตัวเลขที่เก็บไว้ทั้งหมด กราฟย้อนหลังเอากลับมาไม่ได้",
                        yes: typed ? "ลบสถิติ" : "ยกเลิกการเชื่อม", no: typed ? "เก็บไว้" : "เชื่อมไว้ต่อ", deletes: true) {
            await Undo.shared.settle()
            let s: ChannelStats = try await API.send("DELETE", "/v1/hub/channel")
            withAnimation(.move) { stats.set(s); gone = [] }
        }
    }
}

/// Asking TikTok for its numbers, in the system's browser. The page it comes back to hands the answer to the app.
enum ChannelLink {
    @MainActor static func connect() async throws -> ChannelStats {
        await Undo.shared.settle()
        let page: ChannelConnect = try await API.send("POST", "/v1/hub/channel/connect", ["client": "app"])
        guard let url = URL(string: page.url) else { throw APIError(status: 400, message: "เปิดหน้า TikTok ไม่ได้ ลองอีกครั้ง") }
        return try await API.send("POST", "/v1/hub/channel/connected", try answer(await BrowserSheet().open(url, scheme: "edity")))
    }
    /// what came back, or why nothing did
    static func answer(_ back: URL) throws -> [String: String] {
        let q = URLComponents(url: back, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func of(_ n: String) -> String { q.first { $0.name == n }?.value ?? "" }
        guard back.host() == "hub", back.path() == "/channel/connected", !of("code").isEmpty, !of("state").isEmpty else { throw APIError(status: 400, message: "ยังไม่ได้เชื่อม TikTok ใส่ตัวเลขเองต่อได้ หรือเชื่อมใหม่เมื่อพร้อม") }
        return ["code": of("code"), "state": of("state")]
    }
}

/// The line over time, and every day under it.
private struct ChannelHistory: View {
    let days: [ChannelDay]
    let delete: ((ChannelDay) -> Void)?
    @State private var metric = ChannelMetric.followers
    @State private var listed = false
    @State private var shown = 30

    var body: some View {
        let has = ChannelMetric.allCases.filter { m in days.contains { m.of($0) != nil } }, now = has.contains(metric) ? metric : has.first ?? .followers, points = ChannelNumbers.series(days, now)
        Card(spacing: 14) {
            CardHead("ย้อนหลัง")
            if has.count > 1 { Segmented(has.map { ($0, $0.title) }, value: Binding { now } set: { metric = $0 }) }
            if points.count > 1 { ChannelTrend(points: points, metric: now).id(now) } else {
                Note(points.first.map { "มีตัวเลขของวันที่ \(Fmt.thai($0.day)) วันเดียว กราฟขึ้นเมื่อมีวันที่สอง" } ?? "ยังไม่มีตัวเลข กราฟขึ้นเมื่อมีตัวเลขสองวัน", .plain)
            }
            if !days.isEmpty {
                Hairline()
                TextLink(listed ? "ซ่อนตัวเลขทีละวัน" : "ดูตัวเลขทีละวัน") { withAnimation(.move) { listed.toggle() } }
                if listed {
                    VStack(spacing: 0) {
                        ForEach(days.reversed().prefix(shown), id: \.day) { d in
                            if d.day != days.last?.day { Hairline() }
                            HStack(spacing: 8) {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(Fmt.thai(d.day)).font(.app(.body, .medium)).monospacedDigit().foregroundStyle(.ink)
                                    FactLine(has.map { m in "\(m.title) \(m.of(d).map(Fmt.number) ?? "ไม่ได้ใส่")" })
                                }
                                .frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .combine)
                                if let delete { Button { delete(d) } label: { Image(systemName: "trash").font(.fixed(15)).foregroundStyle(.ink2).frame(width: Metrics.touch, height: Metrics.touch).contentShape(.rect) }.buttonStyle(Press()).accessibilityLabel("ลบตัวเลขวันที่ \(Fmt.thai(d.day))") }
                            }
                            .padding(.vertical, 8)
                        }
                    }
                    if days.count > shown { Button("ดูอีก \(min(30, days.count - shown)) วัน") { withAnimation(.move) { shown += 30 } }.buttonStyle(.line) }
                }
            }
        }
    }
}
