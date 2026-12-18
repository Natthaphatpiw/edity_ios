import SwiftUI

/// A template from one sentence: the AI lays out what to film, the words, the sounds and the music.
struct TemplateNewScreen: View {
    @State private var maker = TemplateMaker.shared
    @State private var config = AppConfig.shared
    @State private var session = Session.shared
    @State private var clearing = false

    var body: some View {
        ScrollViewReader { to in
            Screen("เล่าไอเดีย แล้วให้ AI วางเทมเพลต") {
                Text("ยังไม่ต้องมีฟุตเทจ AI วางช่องถ่าย ข้อความ เสียงเอฟเฟกต์ และเพลงให้ แก้ต่อใน Editor ได้ เก็บไว้ใช้เองหรือ\(config.digitalSales ? "ตั้งราคาขาย" : "เผยแพร่ให้คนอื่นใช้")ก็ได้").font(.app(.small)).foregroundStyle(.ink2).padding(.horizontal, 4)
                idea
                if let s = maker.spec { result(s).id("result"); publish } else { sample }
            } bottom: {
                if let p = maker.problem { Note(p, .bad) }
                ToolStopped(tool: maker.tool, asked: \.words)
                if maker.busy == .making {
                    MayClose("เทมเพลต")
                    ToolWorking(title: maker.tool.resumed ? "วางเทมเพลตที่ค้างไว้ต่อ" : "AI กำลังวางเทมเพลต") { maker.tool.giveUp() }
                }
                else if maker.spec != nil { Button(maker.busy == .opening ? "กำลังเปิด Editor" : "ลองใช้ใน Editor") { Task { await maker.tryOut() } }.buttonStyle(.inkLarge).disabled(maker.busy != nil) }
                else { Button { maker.make() } label: { PillWords("ให้ AI วางเทมเพลต", note: cost) }.buttonStyle(.inkLarge) }
            }
            .onChange(of: maker.cards) { if maker.spec != nil { Task { try? await Task.sleep(for: .milliseconds(200)); withAnimation(.move) { to.scrollTo("result", anchor: .top) } } } }
        }
        .task(id: session.user?.id) { await maker.open() }
        .onChange(of: [maker.title, maker.desc, "\(maker.premium)"]) { maker.keep() }
    }

    private var cost: String? { session.freeAI ? nil : AI.shared.status?.credits?.typical?.template.map { "ราว \(Int($0)) เครดิต" } }

    // MARK: the idea

    private var idea: some View {
        Card(spacing: 16) {
            TextInput("ไอเดียของคุณ", text: $maker.idea, prompt: "เช่น รีวิวเซรั่ม 3 ขั้น เปิดด้วยปัญหาผิว ปิดด้วยราคาโปร", lines: 3...8)
            if maker.spec == nil {
                VStack(spacing: 0) {
                    ForEach(TemplateMaker.ideas, id: \.self) { x in
                        if x != TemplateMaker.ideas.first { Hairline() }
                        Button { Haptic.pick(); maker.idea = x; maker.problem = nil } label: { HStack(spacing: 12) { Text(x).font(.app(.small)).foregroundStyle(.ink2).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading); Image(systemName: "plus").font(.system(size: 13, weight: .semibold)).foregroundStyle(.n400) }.padding(.vertical, 8).frame(minHeight: Metrics.touch).contentShape(.rect) }.buttonStyle(RowPress())
                    }
                }
            }
            Field("สัดส่วน") { Segmented([("9:16", "9:16 TikTok"), ("3:4", "3:4 Lemon8")], value: $maker.aspect) }
            Field("ยาวราว") { Segmented([15, 20, 30, 45].map { ($0, "\($0) วิ") }, value: $maker.seconds) }
            if maker.spec != nil { Button("วางใหม่จากไอเดียนี้") { maker.make() }.buttonStyle(.lineLarge).disabled(maker.busy != nil) }
        }
        .disabled(maker.busy == .making)
    }

    private var sample: some View {
        Card {
            CardHead(maker.busy == .making ? "กำลังวางช่องถ่ายทีละช่อง" : "หน้าตาเทมเพลตที่ได้", sub: maker.busy == .making ? nil : "จากไอเดีย “\(TemplateMaker.ideas[0])”")
            if maker.busy != .making { SampleTag() }
            VStack(spacing: 0) {
                ForEach(TemplateMaker.sample, id: \.0) { label, text, at in
                    if at != "0:00" { Hairline() }
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text(at).font(.app(.small)).monospacedDigit().foregroundStyle(.ink2).frame(minWidth: 34, alignment: .leading)
                        VStack(alignment: .leading, spacing: 2) { Text(label).font(.app(.body, .medium)).foregroundStyle(.ink); Text(text).font(.app(.small)).foregroundStyle(.ink2) }.frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 11).accessibilityElement(children: .combine)
                }
            }
            .opacity(maker.busy == .making ? 0.45 : 1)
            Text("ทุกช่องมีคำแนะนำว่าต้องถ่ายอะไร พร้อมเสียงเอฟเฟกต์ตรงจังหวะและเพลงประกอบ").font(.app(.small)).foregroundStyle(.ink2)
        }
    }

    // MARK: what came back

    private func result(_ s: TemplateSpec) -> some View {
        Card(spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(s.slots.count) ช่อง \(Int(maker.length.rounded())) วินาที").font(.app(.heading, .semibold)).monospacedDigit().foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                    FactLine("หมวด\(Labels.templateCategories[s.category])", TemplateWords.song(s.music), "โทน\(TemplateWords.look(s.filterPreset))")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                TextLink("ล้าง") { clearing = true }.disabled(maker.busy != nil).confirmationDialog("ล้างเทมเพลตนี้ไหม", isPresented: $clearing, titleVisibility: .visible) { Button("ล้างเทมเพลตนี้", role: .destructive) { withAnimation(.move) { maker.clear() } }; Button("เก็บไว้", role: .cancel) {} }
            }
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(Array(s.slots.enumerated()), id: \.offset) { i, slot in
                        VStack(alignment: .leading, spacing: 5) {
                            Picture(maker.cards.indices.contains(i) ? maker.cards[i] : nil).aspectRatio(s.aspectRatio.shape, contentMode: .fit).clipShape(.rect(cornerRadius: 16, style: .continuous)).accessibilityLabel("ช่อง \(i + 1): \(slot.label)")
                            Text("\(String(format: "%.1f", slot.duration)) วิ").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2)
                            ForEach(Array(s.texts.filter { Int($0.slot) == i }.enumerated()), id: \.offset) { _, x in Text(x.text).font(.app(.tiny)).foregroundStyle(.ink).padding(.horizontal, 8).padding(.vertical, 5).background(.n100, in: .rect(cornerRadius: 9, style: .continuous)) }
                        }
                        .frame(width: 132, alignment: .leading)
                    }
                }
                .padding(.horizontal, Metrics.cardPadding)
            }
            .scrollIndicators(.hidden).padding(.horizontal, -Metrics.cardPadding)
            VStack(alignment: .leading, spacing: 10) {
                TextInput("ปรับต่อ", text: $maker.tweak, prompt: "เช่น เพิ่มช่องโชว์ราคา ตัดให้เหลือ 15 วิ", lines: 1...4)
                Button("ปรับ") { maker.make(again: true) }.buttonStyle(.line)
            }
            .disabled(maker.busy != nil)
        }
        .opacity(maker.busy == .making ? 0.5 : 1)
    }

    private var publish: some View {
        Card(spacing: 16) {
            CardHead("ใช้เองหรือเผยแพร่")
            TextInput("ชื่อเทมเพลต", text: $maker.title, limit: 40)
            TextInput("เหมาะกับคลิปแบบไหน", text: $maker.desc, lines: 1...4, limit: 160)
            if config.digitalSales {
                Field("ใครใช้ได้") { Segmented([(false, "ทุกคน ฟรี"), (true, "พรีเมียม")], value: $maker.premium) }
                if maker.premium { Text("คนที่ใช้แพ็กเกจฟรีปลดล็อกด้วยเครดิต สมาชิก Pro ใช้ได้เลย คุณได้ส่วนแบ่งเป็นเงินตามจำนวนสมาชิก Pro ที่ใช้เทมเพลตนี้ตัดคลิปจนเสร็จในแต่ละเดือน").font(.app(.small)).foregroundStyle(.ink2) }
            }
            VStack(spacing: 10) {
                if session.signedIn {
                    Button(maker.busy == .publishing ? "กำลังเผยแพร่" : maker.premium && config.digitalSales ? "เผยแพร่แบบพรีเมียม" : "เผยแพร่ให้ใช้ฟรี") { Task { await maker.publish(true) } }.buttonStyle(.lineLarge)
                    Button(maker.busy == .keeping ? "กำลังเก็บ" : "เก็บไว้ใช้เอง") { Task { await maker.publish(false) } }.buttonStyle(.lineLarge)
                } else { Button("เข้าสู่ระบบเพื่อเผยแพร่") { Router.shared.signIn() }.buttonStyle(.lineLarge) }
            }
            .disabled(maker.busy != nil)
        }
    }
}
