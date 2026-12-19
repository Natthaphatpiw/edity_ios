import SwiftUI

/// Three openings for one clip, to find out which one stops people: from the clip's own best moments, or filmed separately.
struct OpeningsSheet: View {
    static let credits = 8
    private enum Way { case clip, takes }
    let video: CreatorVideo
    @State private var way: Way
    @State private var job = ClipJob()
    @State private var desk: OpeningsDesk

    init(video: CreatorVideo) {
        self.video = video
        let d = OpeningsDesk.of(video)
        _desk = State(initialValue: d)
        // filmed openings that were not finished are what the person came back for
        _way = State(initialValue: d.takes != nil ? .takes : .clip)
    }

    var body: some View {
        ClipSheet(job) {
            Group { if way == .clip { OpeningsFromClip(video: video, job: job, desk: desk) { picker } } else { OpeningsFromTakes(video: video, job: job, desk: desk) { picker } } }
        }
    }
    private var picker: some View { Segmented([(Way.clip, "จากคลิปนี้"), (.takes, "ถ่ายช่วงเปิดมาเพิ่ม")], value: $way).disabled(job.busy || desk.tool.busy).opacity(job.busy || desk.tool.busy ? 0.5 : 1).onChange(of: way) { job.forget() } }
}

/// the finished versions, each one a tap away
struct MadeClips: View {
    let items: [CreatorVideo]
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Card {
            CardHead("เก็บเข้าคลังแล้ว \(items.count) คลิป", sub: "ลงหรือยิงแอดพร้อมกันด้วยงบเท่ากัน 2 ถึง 3 วัน แล้วเก็บแบบที่คนดูเกิน 3 วินาทีมากที่สุดไว้")
            Rows(items) { v in
                Row(v.variantLabel ?? v.title, sub: Fmt.clock(v.duration), action: { dismiss(); Task { try? await Task.sleep(for: .milliseconds(400)); Router.shared.go(.video(v.id)) } }, media: {
                    ClipCover(v).frame(width: 40, height: 64).background(.ink).clipShape(.rect(cornerRadius: 10, style: .continuous))
                })
            }
        }
    }
}

// MARK: from the clip itself

private struct OpeningsFromClip<Top: View>: View {
    let video: CreatorVideo
    let job: ClipJob
    @Bindable var desk: OpeningsDesk
    @ViewBuilder let top: Top
    @State private var product = ""
    @State private var made: [CreatorVideo] = []
    @State private var topUp = false
    @Environment(\.dismiss) private var dismiss

    private var known: [ClipHearing.Line] { ClipVersions.lines(video) }
    private var picks: [OpeningsDesk.Pick]? { desk.picks }
    private var chosen: [OpeningsDesk.Pick] { (picks ?? []).filter(\.on) }
    private var short: Bool { video.duration < 6 }

    var body: some View {
        Screen("ทำ 3 แบบเปิด", closes: true) {
            top
            if !made.isEmpty, !job.busy { MadeClips(items: made) }
            if short { Note("คลิปต้องยาวอย่างน้อย 6 วินาที", .bad) } else if picks == nil { ask } else if !chosen.isEmpty || made.isEmpty { choice }
        } bottom: {
            ClipJobNote(job: job) { dismiss() }
            if desk.tool.busy {
                MayClose("ช่วงเปิด")
                ToolWorking(title: desk.tool.label ?? "กำลังเลือกช่วงเปิด", began: desk.tool.began) { desk.tool.giveUp() }
            } else if !job.busy, !short {
                ToolStopped(tool: desk.tool, asked: \.product) { topUp = true }
                if picks == nil { Button(action: choose) { PillWords("เลือกช่วงเปิดให้", note: "ใช้ \(OpeningsSheet.credits) เครดิต") }.buttonStyle(.inkLarge) }
                else if !chosen.isEmpty { Button("สร้าง \(chosen.count) คลิป", action: build).buttonStyle(.inkLarge) }
            }
        }
        .sheet(isPresented: $topUp) { TopUpSheet().inSheet() }
        // what was under way when the app was closed goes on
        .task { if desk.tool.open(), product.isEmpty { product = desk.tool.ask?.product ?? "" } }
    }

    private var ask: some View {
        Card(spacing: 16) {
            Text("Edity เลือกช่วงเด็ดในคลิป 3 ช่วง ย้ายมาเปิดเรื่องก่อนเนื้อเดิม พร้อมซูม ข้อความ และเสียง ได้ 3 คลิปเต็มไปลองยิงแอดว่าแบบไหนคนหยุดดูมากกว่า").font(.app(.body)).foregroundStyle(.ink2)
            TextInput("สินค้าหรือเรื่องในคลิป", text: $product, prompt: "เช่น เซรั่มวิตามินซี", limit: 160).disabled(desk.tool.busy)
            if known.isEmpty { Note("คลิปนี้ไม่มีซับที่แก้ได้ Edity ต้องฟังเสียงก่อนเลือก จึงใช้เครดิตเพิ่มตามความยาวคลิป") }
        }
    }

    private var choice: some View {
        Card(spacing: 0) {
            ForEach(Binding { desk.picks ?? [] } set: { desk.picks = $0 }) { $p in
                if p.id > 0 { Hairline() }
                VStack(alignment: .leading, spacing: 10) {
                    Button { Haptic.pick(); p.on.toggle() } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: p.on ? "checkmark.circle.fill" : "circle").font(.system(size: 24)).foregroundStyle(p.on ? .ink : .n400)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(p.hook.label).font(.app(.body, .medium)).foregroundStyle(.ink)
                                Text(p.moves ? "ช่วง \(Fmt.clock(p.hook.from)) ถึง \(Fmt.clock(p.hook.to))" : "เปลี่ยนข้อความเปิด").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2)
                                Text(p.hook.reason).font(.app(.small)).foregroundStyle(.ink2)
                            }
                            .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(minHeight: 44).contentShape(.rect)
                    }
                    .buttonStyle(RowPress()).accessibilityAddTraits(p.on ? .isSelected : [])
                    TextInput("ข้อความขึ้นจอ", text: $p.hook.headline, limit: 60)
                }
                .padding(.vertical, 14).opacity(p.on ? 1 : 0.6)
            }
            Text("ขั้นนี้ไม่ใช้เครดิต เรนเดอร์ในเครื่องของคุณแล้วเก็บเข้าคลัง").font(.app(.small)).foregroundStyle(.ink2).padding(.top, 4)
            if made.isEmpty { TextLink("เลือกช่วงใหม่") { withAnimation(.move) { desk.picks = nil } }.padding(.vertical, 12) }
        }
        .disabled(job.busy)
    }

    private func choose() {
        Router.shared.needAccount {
            desk.tool.dry = { topUp = AppConfig.shared.digitalSales }
            desk.tool.begin(.init(product: product.trimmingCharacters(in: .whitespaces)))
        }
    }

    private func build() {
        let all = chosen
        job.run("กำลังเตรียมคลิป") { step in
            let f = try await ClipVersions.footage(video, id: "body_\(video.id)") { step("กำลังโหลดคลิป", $0 * 0.1) }
            defer { ClipVersions.forget([f]) }
            // words only: on the editable project, when its footage is here, so titles do not pile up
            let editable = all.contains { !$0.moves } ? ClipVersions.editable(video) : nil
            let projects = try await ClipVersions.openings(f, all.map { .init(headline: $0.hook.headline, from: $0.hook.from, to: $0.hook.to, name: "\(video.title) แบบเปิด \($0.id + 1)") }, editable: editable)
            for (i, p) in projects.enumerated() {
                let pick = all[i], n = Double(all.count)
                let v = try await ClipVersions.keep(p, title: "\(video.title) แบบเปิด \(pick.id + 1)", label: "แบบเปิด: \(pick.hook.label)", of: video) { part, storing in step(storing ? "กำลังเก็บแบบที่ \(i + 1)" : "กำลังทำแบบที่ \(i + 1) จาก \(all.count)", 0.1 + 0.9 * (Double(i) + part) / n) }
                VideoStore.shared.add(v)
                made.append(v)
                // done: pressing again after a stop only makes what is missing
                if let at = picks?.firstIndex(where: { $0.id == pick.id }) { desk.picks?[at].on = false }
            }
        }
    }
}

// MARK: filmed separately

private struct OpeningsFromTakes<Top: View>: View {
    struct Take: Identifiable { let id = UUID(); let number: Int; let file: MediaFile; var from: Double; var to: Double; var headline = ""; var frame: UIImage? }
    let video: CreatorVideo
    let job: ClipJob
    let desk: OpeningsDesk
    @ViewBuilder let top: Top
    @State private var takes: [Take] = []
    /// they are from before the app was closed
    @State private var back = false
    @State private var bodyFrom = 0.0
    @State private var subs = true
    @State private var made: [CreatorVideo] = []
    @State private var asking = false
    @State private var picking = false
    @State private var fromFiles = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Screen("ทำ 3 แบบเปิด", closes: true) {
            top
            if !made.isEmpty, !job.busy { MadeClips(items: made) }
            Text("ถ่ายช่วงเปิดใหม่ 3 แบบ แบบละ 3 ถึง 5 วินาที จะอยู่ในไฟล์เดียวแล้วเว้นเงียบระหว่างเทค หรือแยก 3 ไฟล์ก็ได้ Edity ต่อเข้ากับเนื้อคลิปเดิมให้ครบ 3 คลิป").font(.app(.body)).foregroundStyle(.n700).padding(.horizontal, 4)
            if back, !job.busy {
                VStack(alignment: .leading, spacing: 4) {
                    Text("เทคที่ค้างไว้กลับมาแล้ว กดสร้างเพื่อทำต่อ เสียงที่ฟังไปแล้วไม่คิดเครดิตซ้ำ").font(.app(.small)).foregroundStyle(.ink).fixedSize(horizontal: false, vertical: true)
                    Button("ไม่ทำต่อ", action: putAway).buttonStyle(QuietButton())
                }
                .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(.noteSky, in: .rect(cornerRadius: 16, style: .continuous))
            }
            if !takes.isEmpty { editor.disabled(job.busy) }
        } bottom: {
            ClipJobNote(job: job) { dismiss() }
            if !job.busy {
                if takes.isEmpty { Button("เลือกไฟล์ช่วงเปิด") { asking = true }.buttonStyle(.inkLarge) } else {
                    Button("สร้าง \(takes.count) คลิป", action: build).buttonStyle(.inkLarge)
                    Button("เลือกไฟล์ใหม่") { asking = true }.buttonStyle(.lineLarge)
                }
            }
        }
        .confirmationDialog("เลือกช่วงเปิดจากไหน", isPresented: $asking, titleVisibility: .visible) {
            Button("รูปภาพในเครื่อง") { picking = true }
            Button("ไฟล์") { fromFiles = true }
        }
        .mediaPicker($picking, limit: 3, done: take)
        .background { Color.clear.mediaPicker($fromFiles, limit: 3, fromFiles: true, done: take) }
        .onAppear(perform: restore)
        // the filmed takes live only as long as this screen, unless their clips were asked for and are not made yet
        .onDisappear { if !job.busy, desk.takes == nil { ClipVersions.forget(takes.map(\.file)) } }
    }

    @ViewBuilder private var editor: some View {
        Card(spacing: 0) {
            ForEach(Array(takes.enumerated()), id: \.element.id) { i, t in
                if i > 0 { Hairline() }
                HStack(alignment: .top, spacing: 14) {
                    Color.ink.frame(width: 72, height: 128).overlay { if let f = t.frame { Image(uiImage: f).resizable().scaledToFill() } }.clipShape(.rect(cornerRadius: 12, style: .continuous)).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 10) {
                        Text("แบบที่ \(t.number)").font(.app(.body, .medium)).foregroundStyle(.ink)
                        SecondsStep("เริ่ม", $takes[i].from, 0...max(0, t.to - 0.5))
                        SecondsStep("จบ", $takes[i].to, min(t.file.duration, t.from + 0.5)...t.file.duration)
                        TextInput("", text: $takes[i].headline, prompt: "ข้อความขึ้นจอ ไม่ใส่ก็ได้", limit: 60)
                    }
                }
                .padding(.vertical, 14)
                .task(id: t.from) { takes[safe: i]?.frame = await t.file.frame(at: t.from + 0.1, side: 400) }
            }
        }
        Card(spacing: 16) {
            SecondsStep("เนื้อคลิปเดิมเริ่มที่วินาทีที่", $bodyFrom, 0...max(0, video.duration - 2), step: 0.5)
            Text("ข้ามช่วงเปิดเดิมได้ เช่น 3").font(.app(.small)).foregroundStyle(.ink2).padding(.top, -10)
            Hairline()
            SwitchRow("ใส่ซับให้ช่วงเปิด", sub: "ใช้เครดิตเล็กน้อยตามความยาวเสียงพูด ปิดไว้ก็ได้ถ้าจะใส่ข้อความเอง", on: $subs)
        }
    }

    private func take(_ files: [MediaFile]) {
        made = []
        job.run("กำลังอ่านไฟล์") { _ in
            ClipVersions.forget(takes.map(\.file))
            (desk.takes, back) = (nil, false)
            if files.count > 1 { takes = files.enumerated().map { Take(number: $0 + 1, file: $1, from: 0, to: tenth(min($1.duration, 15))) } } else {
                let f = files[0]
                takes = split(f.duration, await ClipHearing.silences(of: f.url)).enumerated().map { Take(number: $0 + 1, file: f, from: $1.0, to: $1.1) }
            }
        }
    }

    /// takes whose clips were asked for before the app was closed
    private func restore() {
        guard takes.isEmpty, let k = desk.takes else { return }
        takes = k.list.map { Take(number: $0.number, file: $0.file, from: $0.from, to: $0.to, headline: $0.headline) }
        (bodyFrom, subs, back) = (k.bodyFrom, k.subs, true)
    }
    private func putAway() {
        ClipVersions.forget(takes.map(\.file))
        withAnimation(.move) { (takes, back) = ([], false) }
        desk.takes = nil
        job.forget()
    }

    private func build() {
        guard bodyFrom <= video.duration - 2 else { return job.fail("เนื้อคลิปต้องเหลืออย่างน้อย 2 วินาที") }
        guard takes.allSatisfy({ $0.to - $0.from >= 0.5 && $0.from >= 0 && $0.to <= $0.file.duration + 0.1 }) else { return job.fail("ช่วงของเทคเปิดไม่ถูกต้อง ตรวจเวลาเริ่มและจบอีกครั้ง") }
        made = []
        let all = takes, start = bodyFrom
        desk.takes = .init(list: all.map { .init(number: $0.number, file: $0.file, from: $0.from, to: $0.to, headline: $0.headline) }, bodyFrom: start, subs: subs)
        job.run("กำลังเตรียมคลิป") { step in
            var spoken: [String: [ClipHearing.Line]] = [:]
            if subs {
                for t in all where spoken[t.file.id] == nil { step("กำลังฟังเสียงเทคเปิด", 0.04); spoken[t.file.id] = try await ClipHearing.speech(ClipHearing.key(of: t.file)) { t.file } }
                await Session.shared.refresh()
            }
            let body = try await ClipVersions.footage(video, id: "body_\(video.id)") { step("กำลังโหลดคลิป", 0.04 + $0 * 0.1) }
            defer { ClipVersions.forget([body]) }
            for (i, t) in all.enumerated() {
                let name = "\(video.title) เทคเปิด \(t.number)", words = t.headline.trimmingCharacters(in: .whitespaces)
                let p = try await ClipVersions.take(t.file, from: t.from, to: t.to, headline: words, lines: spoken[t.file.id] ?? [], body: body, bodyFrom: start, name: video.title)
                let v = try await ClipVersions.keep(p, title: name, label: words.isEmpty ? "เทคเปิดที่ \(t.number)" : "เทคเปิด: \(words.prefix(40))", of: video) { part, storing in step(storing ? "กำลังเก็บแบบที่ \(i + 1)" : "กำลังทำแบบที่ \(i + 1) จาก \(all.count)", 0.14 + 0.86 * (Double(i) + part) / Double(all.count)) }
                VideoStore.shared.add(v)
                made.append(v)
                // closed before the end: only the missing ones are made the next time
                desk.takes?.list.removeAll { $0.number == t.number }
            }
            (desk.takes, back) = (nil, false)
        }
    }

    private func tenth(_ v: Double) -> Double { (v * 10).rounded() / 10 }

    /// three openings filmed in one file: the two longest pauses that leave usable pieces are the cuts
    private func split(_ length: Double, _ quiet: [ClipHearing.Span], into n: Int = 3) -> [(Double, Double)] {
        let least = min(1.2, length / Double(n * 2))
        func edges(_ cuts: [ClipHearing.Span]) -> [ClipHearing.Span] { [.init(start: 0, end: 0)] + cuts + [.init(start: length, end: length)] }
        var cuts: [ClipHearing.Span] = []
        for s in quiet.sorted(by: { $0.end - $0.start > $1.end - $1.start }) where cuts.count < n - 1 {
            let next = (cuts + [s]).sorted { $0.start < $1.start }, e = edges(next)
            if zip(e, e.dropFirst()).allSatisfy({ $1.start - $0.end >= least }) { cuts = next }
        }
        // not enough pauses: equal parts, for the creator to adjust
        guard cuts.count == n - 1 else { return (0..<n).map { (tenth(length * Double($0) / Double(n)), tenth(length * Double($0 + 1) / Double(n))) } }
        let e = edges(cuts)
        return zip(e, e.dropFirst()).map { (tenth(max(0, $0.end - 0.08)), tenth(min(length, $1.start + 0.12))) }
    }
}

/// a moment of a clip, moved a tenth of a second at a time
private struct SecondsStep: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step = 0.1
    init(_ title: String, _ value: Binding<Double>, _ range: ClosedRange<Double>, step: Double = 0.1) { self.title = title; _value = value; self.range = range; self.step = step }
    var body: some View {
        Stepper(value: $value, in: range, step: step) {
            HStack { Text(title).foregroundStyle(.ink2); Spacer(minLength: 4); Text(String(format: "%.1f วิ", value)).foregroundStyle(.ink).monospacedDigit() }.font(.app(.small))
        }
        .accessibilityValue(String(format: "%.1f วินาที", value))
    }
}

private extension Array {
    subscript(safe i: Int) -> Element? { get { indices.contains(i) ? self[i] : nil } set { if let newValue, indices.contains(i) { self[i] = newValue } } }
}
