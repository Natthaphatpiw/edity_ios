import SwiftUI

/// น้อง Edity at the corner of the picture: a tap opens the conversation. Now and then it tells one thing worth knowing.
struct ChatCall: View {
    let model: EditorModel
    let chat: EditorChat
    /// the export was opened before: no need to speak of it
    let exported: Bool
    let tips: EditorTips
    /// the picture is looked at closely: nothing is said over it
    var quiet = false
    @AppStorage("editor.tips.off") private var off = false

    var body: some View {
        if model.panel != .chat, !model.playing || chat.busy {
            VStack(alignment: .trailing, spacing: 8) {
                if let t = tips.now, !model.playing, !chat.busy, !quiet, model.panel == .timeline { bubble(t).transition(Motion.less ? .opacity : .opacity.combined(with: .offset(y: 4))) }
                Button { model.panel = .chat } label: {
                    Image(.starSmall).resizable().scaledToFit().frame(width: 48, height: 48).padding(6)
                        .background { if chat.busy { Circle().fill(.white).lift().overlay { Circle().trim(from: 0, to: max(0.03, chat.shown)).stroke(Color.skyDeep, style: StrokeStyle(lineWidth: 3, lineCap: .round)).rotationEffect(.degrees(-90)) } } }
                }
                .buttonStyle(Press()).accessibilityLabel("น้อง Edity ผู้ช่วยตัดต่อ กดเพื่อเปิดแชต").accessibilityValue(chat.busy ? (chat.questions == nil ? "กำลังทำตามที่ขอ" : "มีคำถาม") : "")
            }
            .padding(8)
            .animation(.move, value: tips.now)
            .task(id: "\(off) \(exported)") { if !off { await tips.run(model, chat, exported: exported) } }
        }
    }

    private func bubble(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Text(text).font(.app(.small)).foregroundStyle(.ink).fixedSize(horizontal: false, vertical: true).padding(.top, 12)
                Button { off = true } label: { Text("ไม่ต้องแสดงเกร็ดอีก").font(.app(.tiny)).underline().foregroundStyle(.ink2).frame(minHeight: Metrics.touch) }.buttonStyle(Press())
            }
            Button { tips.close() } label: { Image(systemName: "xmark").font(.fixed(13, .semibold)).foregroundStyle(.ink2).frame(width: Metrics.touch, height: Metrics.touch).contentShape(.rect) }.buttonStyle(Press()).accessibilityLabel("ปิดเกร็ดนี้")
        }
        .padding(.leading, 14).frame(maxWidth: 260).background(.white, in: .rect(cornerRadius: 18, style: .continuous)).lift()
        .onAppear { AccessibilityNotification.Announcement(text).post() }
    }
}

/// Which tip fits what is being done. Each is said once, never while the clip plays, and two closed in a row end them for this visit.
@MainActor @Observable
final class EditorTips {
    private(set) var now: String?
    @ObservationIgnored private var said: Set<String> = []
    @ObservationIgnored private var closed = 0
    @ObservationIgnored private let opened = Date.now
    @ObservationIgnored private var nextAt = Date.now.addingTimeInterval(12)
    @ObservationIgnored private var goesAt = Date.distantFuture
    @ObservationIgnored private var changedAt = Date.now
    @ObservationIgnored private var seen = (clips: -1, steps: 0, time: 0.0, picked: [String]())
    @ObservationIgnored private var first = false

    func run(_ model: EditorModel, _ chat: EditorChat, exported: Bool) async {
        defer { now = nil }
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(now == nil ? 2 : 0.3))
            let n = model.project.clips.count, at = (clips: n, steps: model.past.count, time: model.time, picked: model.selection)
            if seen.clips == 0, n > 0 { first = true }
            let moved = at != seen || model.isGesturing || model.panel != .timeline
            if moved { changedAt = .now }
            seen = at
            if now != nil {
                // one that nobody closed leaves by itself, at once when the work goes on
                if moved || Date.now > goesAt { now = nil; closed = 0 }
                continue
            }
            guard closed < 2, Date.now > nextAt, Date.now.timeIntervalSince(changedAt) > 4, !model.playing, !chat.busy, model.panel == .timeline, let t = pick(model, exported) else { continue }
            said.insert(t.0)
            if t.0 == "first-clip" { first = false }
            now = t.1
            goesAt = .now.addingTimeInterval(14)
            nextAt = .now.addingTimeInterval(180 + .random(in: 0...60))
        }
    }

    func close() {
        closed += 1
        now = nil
    }

    private func pick(_ model: EditorModel, _ exported: Bool) -> (String, String)? {
        let n = model.project.clips.count
        // nothing to say about an empty timeline: the card on the picture already says what to do, and a tip would lie over it
        guard n > 0 else { return nil }
        let all: [(String, Bool, String)] = [
            ("first-clip", first, "มีคลิปบนไทม์ไลน์แล้ว ลองกดเล่นดูหนึ่งรอบก่อน จะเห็นว่าช่วงไหนควรตัดออก"),
            ("text", model.clip?.isText == true, "เลือกข้อความอยู่ กดที่น้อง Edity แล้วพิมพ์บอกได้ เช่น ให้ใหญ่ขึ้น หรือย้ายมากลางจอ"),
            ("export", n > 0 && !exported && Date.now.timeIntervalSince(opened) > 240, "ตัดเสร็จเมื่อไหร่ กดส่งออกที่มุมขวาบน จะได้ไฟล์วิดีโอไว้โพสต์"),
            ("ask", true, "กดที่น้อง Edity เพื่อพิมพ์สั่งงาน เช่น ตัดช่วงเงียบออกแล้วใส่ซับให้ครบ"),
            ("undo", true, "สิ่งที่ให้ AI แก้ กดย้อนกลับได้เสมอ อยากลองแบบไหนสั่งดูก่อนได้"),
            ("select", n > 1, "เลือกชิ้นบนไทม์ไลน์ก่อนพิมพ์สั่ง น้อง Edity จะรู้ว่าหมายถึงชิ้นไหน"),
        ]
        return all.first { $0.1 && !said.contains($0.0) }.map { ($0.0, $0.2) }
    }
}
