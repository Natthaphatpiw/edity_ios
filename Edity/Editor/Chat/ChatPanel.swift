import SwiftUI

/// Talking with Edity in the tool's place, with the picture still in sight: type what the clip needs, answer its questions, see what changed.
struct ChatPanel: View {
    let model: EditorModel
    @Bindable var chat: EditorChat
    @State private var ideas = true
    @State private var styles = false
    @AppStorage("editor.tips.off") private var tipsOff = false
    @FocusState private var typing: Bool

    private static let first = ["ตัดต่อคลิปรีวิวน้ำหอมอันนี้ให้ดูน่าสนใจหน่อย สำหรับกลุ่มวัยรุ่นที่ชอบน้ำหอม", "ทำเป็นคลิปขายของ TikTok Shop ยาวไม่เกิน 45 วิ มีราคาและปุ่มกดตะกร้า", "ตัดช่วงเงียบกับคำว่า เอ่อ อ่า ออก ใส่ซับให้ครบ เน้นคำสำคัญ", "ทำเวอร์ชัน Lemon8 มินิมอล โทนพาสเทล เพลงชิล ๆ"]
    private static let fixes = ["เฮดไลน์ให้เล็กลงหน่อย แล้วขยับมาตรงกลาง", "ซับทั้งหมดใหญ่ขึ้นอีกนิด", "เพลงเบาลงหน่อย", "ใส่เสียงวิบวับตอนโชว์ขวด", "ขอสั้นลงเหลือ 30 วิ"]
    private static let looks = [("kol-review", "ป้ายยา KOL"), ("beauty-glam", "บิวตี้/น้ำหอม"), ("teen-fast", "วัยรุ่นเร็วปัง"), ("tiktok-shop", "ขายของ"), ("honest-review", "รีวิวจริงใจ"), ("lemon8-minimal", "Lemon8 มินิมอล")]

    var body: some View {
        VStack(spacing: 0) {
            head
            Hairline()
            ScrollViewReader { reader in
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        if chat.messages.isEmpty { hello }
                        ForEach(chat.messages) { m in
                            if let w = m.words { ChatWords(words: w, about: m.about).id(m.id) } else if let a = m.answer { ChatAnswer(model: model, chat: chat, answer: a).id(m.id) }
                        }
                        if let q = chat.questions { ChatQuestions(q: q, answer: chat.reply).id("questions") }
                        if !chat.busy, ideas {
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(chat.edited ? Self.fixes : Self.first, id: \.self) { t in
                                    Button {
                                        chat.draft = t
                                        typing = true
                                    } label: { Text(t).font(.app(.small)).foregroundStyle(.ink2).multilineTextAlignment(.leading).padding(.horizontal, 14).padding(.vertical, 8).frame(minHeight: Metrics.touch).background(.n100, in: .rect(cornerRadius: 20, style: .continuous)) }.buttonStyle(Press())
                                }
                            }
                        }
                        Color.clear.frame(height: 1).id("end")
                    }
                    .padding(16)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: chat.messages.count) { follow(reader) }
                .onChange(of: chat.busy) { follow(reader) }
                .onChange(of: chat.questions == nil) { follow(reader) }
            }
            foot
        }
        .environment(\.inCard, true)
    }

    /// questions and a finished answer are read from their first line, anything else from the newest
    private func follow(_ reader: ScrollViewProxy) {
        Task {
            withAnimation(.move) {
                if chat.questions != nil { reader.scrollTo("questions", anchor: .top) } else if !chat.busy, let last = chat.messages.last { reader.scrollTo(last.id, anchor: .top) } else { reader.scrollTo("end", anchor: .bottom) }
            }
        }
    }

    private var head: some View {
        HStack(spacing: 10) {
            Image(.starSmall).resizable().scaledToFit().frame(width: 34, height: 34).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text("น้อง Edity").font(.app(.body, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                Text("ผู้ช่วย AI \(chat.busy ? "กำลังทำตามที่ขอ" : "พิมพ์สั่งตัดต่อได้เลย")").font(.app(.tiny)).foregroundStyle(.ink2)
            }
            Spacer(minLength: 0)
            Menu {
                Button(ideas ? "ซ่อนตัวอย่างคำสั่ง" : "แสดงตัวอย่างคำสั่ง", systemImage: "lightbulb") { withAnimation(.move) { ideas.toggle() } }
                Button("เริ่มแชตใหม่", systemImage: "square.and.pencil") { withAnimation(.move) { chat.clear() } }.disabled(chat.busy || chat.messages.isEmpty)
                if tipsOff { Button("เปิดเกร็ดจากน้อง Edity อีกครั้ง", systemImage: "text.bubble") { tipsOff = false } }
            } label: { Image(systemName: "ellipsis").font(.fixed(16, .semibold)).foregroundStyle(.ink).frame(width: Metrics.touch, height: Metrics.touch).contentShape(.rect) }.accessibilityLabel("ตัวเลือกของแชต")
            Button("เสร็จ") { typing = false; model.panel = .timeline }.buttonStyle(.inkSmall)
        }
        .padding(.leading, 14).padding(.trailing, 12).padding(.vertical, 8)
    }

    private var hello: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(chat.edited ? "อยากแก้ตรงไหน บอกได้เลย" : "อยากได้คลิปแบบไหน บอกได้เลย").font(.app(.body, .semibold)).foregroundStyle(.ink)
            Text(chat.edited ? "พิมพ์เหมือนบอกคนตัดต่อ เช่น “ตัวหนังสือคำว่า … ให้เล็กลงแล้วขยับมาตรงกลาง” หรือแตะเลือกชิ้นบนจอก่อนแล้วค่อยพิมพ์สั่ง" : "พิมพ์เป็นภาษาธรรมดา น้อง Edity จะตัดต่อลงไทม์ไลน์ให้ แก้ต่อเองได้ทุกชิ้น และกดย้อนกลับได้ตลอด").font(.app(.small)).foregroundStyle(.ink2)
            if !model.project.assets.contains(where: \.isVideo) { Button("เพิ่มวิดีโอที่แท็บ “คลิป” ก่อนนะ") { model.panel = .media }.font(.app(.small, .medium)).foregroundStyle(.warn).frame(minHeight: Metrics.touch).buttonStyle(Press()) }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(.n100, in: .rect(cornerRadius: 18, style: .continuous))
    }

    private var foot: some View {
        VStack(spacing: 8) {
            if !chat.edited, styles {
                ScrollView(.horizontal) { HStack(spacing: 8) { ForEach(Self.looks, id: \.0) { id, name in Chip(name, on: chat.style == id) { chat.style = chat.style == id ? nil : id } } } }.scrollIndicators(.hidden)
            }
            if let c = model.clip {
                HStack(spacing: 4) {
                    Text("กำลังเลือก: \(EditorChat.name(c))").font(.app(.small)).foregroundStyle(.skyInk).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                    Button { model.select([]) } label: { Image(systemName: "xmark").font(.fixed(13, .semibold)).foregroundStyle(.skyInk).frame(width: Metrics.touch, height: Metrics.touch).contentShape(.rect) }.buttonStyle(Press()).accessibilityLabel("ยกเลิกการเลือก")
                }
                .padding(.leading, 14).background(.noteSky, in: .rect(cornerRadius: 14, style: .continuous))
            }
            AINotice(what: "ผู้ช่วย AI")
            HStack(alignment: .bottom, spacing: 8) {
                TextField("", text: $chat.draft, prompt: Text(chat.edited ? "อยากแก้อะไร พิมพ์บอกได้เลย" : "พิมพ์สิ่งที่อยากได้ เช่น ตัดคลิปรีวิวน้ำหอมให้น่าสนใจสำหรับวัยรุ่น").foregroundStyle(.muted), axis: .vertical)
                    .font(.app(.body)).lineLimit(1...5).focused($typing).padding(.horizontal, 16).padding(.vertical, 11).frame(minHeight: 48).background(.n100, in: .rect(cornerRadius: 24, style: .continuous)).typedBox(24).accessibilityLabel("ข้อความถึงน้อง Edity")
                if chat.busy { round("stop.fill", "หยุด", .ink) { chat.stop() } } else {
                    round("arrow.up", "ส่ง", .skyDeep) {
                        typing = false
                        chat.send(chat.draft)
                    }
                    .disabled(chat.draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty).opacity(chat.draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.35 : 1)
                }
            }
            HStack(spacing: 8) {
                if !chat.edited { Chip("แนวคลิป", on: styles || chat.style != nil) { withAnimation(.move) { styles.toggle() } } }
                Spacer(minLength: 0)
                Menu {
                    Picker("โหมดตัดต่อ", selection: $chat.tier) {
                        Text("โปร ดูคลิปและตรวจงานครบทุกขั้น").tag(CutOrder.Tier.pro)
                        Text("สมดุล ไวและประหยัดเครดิตลงราว 30%").tag(CutOrder.Tier.balanced)
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text("โหมด\(chat.tier == .pro ? "โปร" : "สมดุล")").font(.app(.small, .medium))
                        Image(systemName: "chevron.up.chevron.down").font(.fixed(12)).foregroundStyle(.muted)
                    }
                    .foregroundStyle(.ink).frame(minHeight: Metrics.touch).contentShape(.rect)
                }
                .disabled(chat.busy).accessibilityLabel("โหมดตัดต่อ").accessibilityValue(chat.tier == .pro ? "โปร" : "สมดุล")
            }
        }
        .padding(.horizontal, 12).padding(.top, 8).padding(.bottom, 8)
        .overlay(alignment: .top) { Hairline() }
    }

    private func round(_ symbol: String, _ label: String, _ ground: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol).font(.fixed(17, .semibold)).foregroundStyle(.white).frame(width: 48, height: 48).background(ground, in: .circle) }.buttonStyle(Press()).accessibilityLabel(label)
    }
}

/// The AI tools need an account with credits. Cutting by hand works without one.
struct AINotice: View {
    let what: String
    @State private var session = Session.shared

    var body: some View {
        if !session.signedIn {
            box("\(what) ต้องเข้าสู่ระบบก่อน สมัครใหม่ได้เครดิตฟรี งานในหน้านี้บันทึกในเครื่องไว้แล้ว ส่วนการตัดต่อเองใช้ได้โดยไม่ต้องมีบัญชี") { TextLink("เข้าสู่ระบบหรือสมัครฟรี") { Router.shared.signIn() } }
        } else if let u = session.user, u.status != "trial" {
            if u.status == "suspended" { box("บัญชีนี้ถูกพักการใช้ AI ไว้ ติดต่อทีม Edity ระหว่างนี้ตัดต่อเองได้ตามปกติ") {} } else if u.credits <= 0 {
                box("เครดิตหมดแล้ว AI จะทำงานต่อเมื่อเติมเครดิต ระหว่างนี้ตัดต่อเองได้ตามปกติ") { if AppConfig.shared.digitalSales { TextLink("เติมเครดิต") { Router.shared.sheet = .topUp } } }
            }
        }
    }

    private func box(_ text: String, @ViewBuilder _ link: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(text).font(.app(.small)).foregroundStyle(.ink).fixedSize(horizontal: false, vertical: true)
            link()
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(.n100, in: .rect(cornerRadius: 16, style: .continuous))
    }
}
