import SwiftUI

/// One template: how it plays, what has to be filmed, what it costs, and the way into the editor.
struct TemplateScreen: View {
    let id: String
    private struct Answer: Decodable { var template: ShelfTemplate; var related: [ClipTemplate]? }
    @State private var page: Loader<Answer>
    @State private var config = AppConfig.shared
    @State private var session = Session.shared
    @State private var picking = false
    @State private var opening = false

    init(id: String) { self.id = id; _page = State(initialValue: Loader { try await API.get("/v1/templates/\(id)") }) }

    var body: some View {
        Screen("เทมเพลต", refresh: { await page.load() }) {
            Load(page) { a in content(a) } skeleton: {
                Bone().aspectRatio(9 / 16, contentMode: .fit).frame(maxHeight: 420).clipShape(.rect(cornerRadius: 28, style: .continuous)).frame(maxWidth: .infinity)
                CardBones(count: 2, height: 180)
            }
        } trailing: {
            if let t = page.value?.template { RoundButton(t.saved ? "bookmark.fill" : "bookmark", t.saved ? "บันทึกไว้แล้ว" : "บันทึกไว้ดูทีหลัง") { Router.shared.needAccount { Task { await keep() } } } }
            if let t = page.value?.template.template, t.status == "published", !t.removed {
                let link = PageLink("/templates/\(t.id)", t.title)
                // nobody reports what Edity made, or their own
                if t.author.handle == "edity" || t.author.id == session.user?.id { ShareRound(link.path, link.title) }
                else { SafetyMenu(what: .init(target: .template, id: t.id, name: t.title), label: "รายงานเทมเพลตนี้", page: link) }
            }
        } bottom: { if let t = page.value?.template { main(t) } }
        .mediaPicker($picking, kinds: [.video, .image], limit: max(1, Int(page.value?.template.template.slotCount ?? 1))) { f in Task { await use(f) } }
        .onPaid(.proPlan) { await page.load() }
        .onPaid(.credits) { await session.refresh() }
        .onChange(of: session.user?.id) { Task { await page.load() } }
    }

    // MARK: what is on the page

    @ViewBuilder private func content(_ a: Answer) -> some View {
        let t = a.template.template
        VStack(alignment: .leading, spacing: 4) {
            Text(t.title).font(.app(.title, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
            if !t.description.isEmpty { Text(t.description).font(.app(.body)).foregroundStyle(.n700) }
        }
        .padding(.horizontal, 2).frame(maxWidth: .infinity, alignment: .leading)
        if t.removed { RemovedNote(.template) }
        Group {
            if let v = t.previewVideo, let url = Hosts.media(v) { LoopPlayer(url: url, shape: t.aspectRatio.shape, poster: t.cover, label: "ตัวอย่างเทมเพลต \(t.title)") }
            else { Picture(t.cover).aspectRatio(t.aspectRatio.shape, contentMode: .fit).background(.ink).clipShape(.rect(cornerRadius: 28, style: .continuous)).accessibilityHidden(true) }
        }
        .frame(maxHeight: 440).frame(maxWidth: .infinity)
        Card {
            HStack(alignment: .firstTextBaseline) {
                Text(price(a.template)).font(.app(.title, .semibold)).monospacedDigit().foregroundStyle(.ink)
                Spacer(minLength: 12)
                if t.price > 0, config.digitalSales || a.template.owned { Text(a.template.owned ? "ใช้ได้ไม่จำกัด" : "ปลดล็อกครั้งเดียว ใช้ได้ตลอด").font(.app(.small)).foregroundStyle(.ink2).multilineTextAlignment(.trailing) }
            }
            if !a.template.locked {
                ActionButton("เปิดใน Editor ก่อน ใส่คลิปทีหลัง", busy: "กำลังเปิด Editor", style: .lineLarge) { await use([]) }.disabled(opening)
                Text("เลือกหลายไฟล์ได้ คลิปจะเรียงลงช่องตามลำดับ ช่องที่เหลือใส่ต่อใน Editor").font(.app(.small)).foregroundStyle(.ink2)
            }
            VStack(spacing: 0) {
                HStack(spacing: 8) { Text("โดย").foregroundStyle(.ink2); Spacer(); Text(t.author.handle == "edity" ? "ทีม Edity" : "@\(t.author.handle)").foregroundStyle(.ink); if t.isSample { SampleTag() } }.font(.app(.label)).padding(.vertical, 9)
                Pair("ความยาว", "\(Int(t.slotCount)) ช่อง \(Int(t.duration.rounded())) วินาที")
                Pair("สัดส่วน", t.aspectRatio.rawValue == "3:4" ? "แนวตั้ง 3:4" : "แนวตั้ง 9:16")
                Pair("เพลง", TemplateWords.song(t.spec.music))
                Pair("โทนสี", TemplateWords.look(t.spec.filterPreset))
                Pair("เสียงเอฟเฟกต์", "\(t.spec.sfx.count) จุด")
            }
            if !t.tags.isEmpty { Text(t.tags.map { "#\($0)" }.joined(separator: "  ")).font(.app(.small)).foregroundStyle(.ink2) }
        }
        Card { CardHead("ช่องที่ต้องถ่าย"); SlotList(spec: t.spec) }
        let near = (a.related ?? []).filter { config.digitalSales || $0.price <= 0 }
        if !near.isEmpty {
            CardHead("เทมเพลตใกล้เคียง").padding(.horizontal, 4).padding(.top, 10)
            ScrollView(.horizontal) { HStack(alignment: .top, spacing: 12) { ForEach(onePerKind(near, 6)) { TemplateTile(template: $0).frame(width: 142) } }.padding(.horizontal, Metrics.gutter) }.scrollIndicators(.hidden).padding(.horizontal, -Metrics.gutter)
        }
    }

    private func price(_ t: ShelfTemplate) -> String { t.template.price <= 0 ? "ฟรี" : t.owned ? "ปลดล็อกแล้ว" : config.digitalSales ? "\(t.cost) เครดิต" : "พรีเมียม" }

    // MARK: the way in

    @ViewBuilder private func main(_ t: ShelfTemplate) -> some View {
        if !t.locked {
            Button(opening ? "กำลังเตรียม Editor" : "เลือกคลิปใส่ \(Int(t.template.slotCount)) ช่อง") { picking = true }.buttonStyle(.inkLarge).disabled(opening)
        } else if !config.digitalSales {
            Text("เทมเพลตนี้ยังไม่เปิดให้ใช้ในแอป").font(.app(.small)).foregroundStyle(.ink2).frame(maxWidth: .infinity)
        } else if session.signedIn {
            ActionButton("ปลดล็อกด้วย \(t.cost) เครดิต", busy: "กำลังปลดล็อก", style: .inkLarge) { try await unlock() }
            if !session.isPro { HStack(spacing: 4) { Text("หรือ").foregroundStyle(.ink2); TextLink("สมัคร Pro แล้วใช้ได้ทุกเทมเพลต") { Router.shared.go(.hubPlan) } }.font(.app(.small)) }
        } else {
            Button("เข้าสู่ระบบเพื่อปลดล็อก") { Router.shared.signIn { Task { await page.load() } } }.buttonStyle(.inkLarge)
        }
    }

    private func use(_ files: [MediaFile]) async {
        guard let t = page.value?.template.template, !opening else { return }
        opening = true
        defer { opening = false }
        struct Spec: Decodable { var spec: TemplateSpec }
        do {
            let a: Spec = try await API.send("POST", "/v1/templates/\(id)/use")
            await TemplateUse.open(a.spec, name: t.title, files: files, id: id)
        } catch {
            files.forEach(MediaFile.discard)
            if error.api?.status == 402 { Toast.show("ปลดล็อกเทมเพลตนี้ก่อนจึงจะใช้ได้", .bad); await page.load() } else { Problem.show(error) }
        }
    }

    private func unlock() async throws {
        do {
            try await API.tell("POST", "/v1/templates/\(id)/unlock-credits")
            Haptic.done()
            Toast.show("ปลดล็อกแล้ว")
            await page.load()
            await session.refresh()
        } catch where error.api?.outOfCredits == true || error.api?.status == 402 { Router.shared.sheet = .topUp }
    }

    private func keep() async {
        guard var a = page.value else { return }
        let was = a.template.saved
        a.template.saved = !was
        page.set(a)
        Haptic.pick()
        do { try await API.tell("POST", "/v1/templates/\(id)/save") } catch { a.template.saved = was; page.set(a); Problem.show(error) }
    }
}

enum TemplateWords {
    static func song(_ id: String) -> String { ["upbeat-pop": "อัปบีต ป๊อปสดใส", "hype-trap": "แทร็ปมันส์", "chill-lofi": "ชิลโลไฟ", "luxury-ambient": "หรูหรา นุ่มลึก"][id] ?? "ไม่ใส่เพลง" }
    static func look(_ id: String) -> String { Labels.filterPresets.has(id) ? Labels.filterPresets[id] : "ปกติ" }
}

/// every shot in order: when, what, how, the words on it
struct SlotList: View {
    let spec: TemplateSpec
    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(spec.slots.enumerated()), id: \.offset) { i, s in
                if i > 0 { Hairline() }
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(Fmt.clock(spec.slots.prefix(i).reduce(0) { $0 + $1.duration })).font(.app(.small)).monospacedDigit().foregroundStyle(.ink2).frame(minWidth: 34, alignment: .leading)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.label).font(.app(.body, .medium)).foregroundStyle(.ink)
                        if !s.hint.isEmpty { Text(s.hint).font(.app(.small)).foregroundStyle(.ink2) }
                        let words = spec.texts.filter { Int($0.slot) == i }
                        if !words.isEmpty { Flow(spacing: 6) { ForEach(Array(words.enumerated()), id: \.offset) { _, x in Text("“\(x.text)”").font(.app(.small)).foregroundStyle(.ink).padding(.horizontal, 10).padding(.vertical, 5).background(.n100, in: .rect(cornerRadius: 9, style: .continuous)) } }.padding(.top, 6) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(String(format: "%.1f", s.duration)) วิ").monospacedDigit()
                        if i > 0, !s.transition.isEmpty, s.transition != "none" { Text(Labels.transitionLabels[s.transition]) }
                    }
                    .font(.app(.small)).foregroundStyle(.ink2)
                }
                .padding(.vertical, 12).accessibilityElement(children: .combine)
            }
        }
    }
}
