import SwiftUI

struct ChatWords: View {
    let words: String
    let about: String?
    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            if let about { Text("อ้างถึง: \(about)").font(.app(.tiny)).foregroundStyle(.ink2) }
            Text(words).font(.app(.body)).foregroundStyle(.skyInk).padding(.horizontal, 14).padding(.vertical, 9).background(.noteSky, in: UnevenRoundedRectangle(topLeadingRadius: 18, bottomLeadingRadius: 18, bottomTrailingRadius: 18, topTrailingRadius: 6, style: .continuous))
        }
        .padding(.leading, 36).frame(maxWidth: .infinity, alignment: .trailing)
    }
}

/// One line and one bar while Edity works; then what it did, what to know about it, and the way back.
struct ChatAnswer: View {
    let model: EditorModel
    let chat: EditorChat
    let answer: EditorChat.Answer

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !answer.done { working }
            if let t = answer.trouble { Note(t, .bad) }
            if let h = answer.held {
                Text(h.line).font(.app(.small)).foregroundStyle(.ink2).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    if let a = h.action { Button(a) { chat.again() }.buttonStyle(.lineSmall).environment(\.inCard, false) }
                    Button("ไม่ทำต่อ") { chat.giveUp() }.buttonStyle(QuietButton())
                }
                .disabled(chat.busy)
            }
            if let r = answer.reply, !r.isEmpty { Text(r).font(.app(.body)).foregroundStyle(.ink).fixedSize(horizontal: false, vertical: true) }
            if let id = answer.beside { Button("เปิดคลิปที่ตัดเสร็จ") { chat.open(beside: id) }.buttonStyle(.lineSmall).environment(\.inCard, false).disabled(chat.busy) }
            if let m = answer.made {
                if let again = answer.again {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("ตอนนี้คนใช้เยอะ น้อง Edity เลยตัดแบบด่วนให้ก่อน").font(.app(.small, .medium)).foregroundStyle(.skyInk)
                        TextLink("ลองตัดใหม่อีกครั้ง") { chat.send("ลองตัดใหม่อีกครั้ง", whole: true, prompt: again) }.disabled(chat.busy)
                    }
                    .padding(12).frame(maxWidth: .infinity, alignment: .leading).background(.noteSky, in: .rect(cornerRadius: 14, style: .continuous))
                }
                let s = m.stats
                HStack(spacing: 6) {
                    fact("ความยาว", "\(Int(s.originalDuration.rounded()))→\(Int(s.finalDuration.rounded())) วิ")
                    fact("ข้อความ/ซับ", "\(Int(s.captions + s.texts))")
                    fact("เสียง/เอฟเฟกต์", "\(Int(s.sfx + s.music + s.zooms + s.effects))")
                }
            }
            if !answer.warnings.isEmpty { Note(answer.warnings.prefix(6).joined(separator: "\n"), .warn) }
            if chat.canUndo(answer) { Button { model.undo() } label: { Label("ย้อนกลับ", systemImage: "arrow.uturn.backward") }.buttonStyle(.lineSmall).environment(\.inCard, false) }
            if answer.made != nil { PanelHint("แก้ต่อได้ทุกชิ้นบนไทม์ไลน์ หรือพิมพ์สั่งแก้ตรงนี้ได้เลย เช่น “ซับใหญ่ขึ้น” “ขอสั้นลงเหลือ 30 วิ”") }
            if let c = answer.spent { Text(c.free ? "บัญชีทดลองใช้: ไม่หักเครดิต (ปกติราว \(Fmt.number(c.credits)))" : "ใช้ไป \(Fmt.number(c.credits)) เครดิต เหลือ \(Fmt.number(c.left))").font(.app(.tiny)).monospacedDigit().foregroundStyle(.ink2) }
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(.n100, in: UnevenRoundedRectangle(topLeadingRadius: 6, bottomLeadingRadius: 18, bottomTrailingRadius: 18, topTrailingRadius: 18, style: .continuous)).padding(.trailing, 20)
    }

    private var working: some View {
        let asks = chat.questions != nil, part = min(99, Int((chat.shown * 100).rounded()))
        return HStack(spacing: 12) {
            Image(.starSmall).resizable().scaledToFit().frame(width: 42, height: 42).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(asks ? "ขอถามก่อนสักนิด ตอบด้านล่างได้เลย" : answer.resumed ? "กำลังทำต่อจากที่ค้างไว้" : "กำลังทำตามที่ขอ").font(.app(.small, .medium)).foregroundStyle(.ink)
                    Spacer(minLength: 0)
                    if !asks { Text("\(part)%").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2) }
                }
                if !asks { Meter(max(0.03, chat.shown), height: 6) }
                if !asks, chat.keeping { Text("ปิดแอปไปก่อนได้ กลับมาแล้วทำต่อให้").font(.app(.tiny)).foregroundStyle(.ink2) }
            }
        }
        .accessibilityElement(children: .ignore).accessibilityLabel(asks ? "น้อง Edity มีคำถาม" : "กำลังทำตามที่ขอ").accessibilityValue(asks ? "" : "\(part)%")
    }

    private func fact(_ label: String, _ value: String) -> some View {
        VStack(spacing: 0) {
            Text(value).font(.app(.small, .semibold)).monospacedDigit().foregroundStyle(.ink)
            Text(label).font(.app(.tiny)).foregroundStyle(.ink2)
        }
        .lineLimit(1).minimumScaleFactor(0.8).padding(8).frame(maxWidth: .infinity).background(.white, in: .rect(cornerRadius: 12, style: .continuous)).accessibilityElement(children: .combine)
    }
}
