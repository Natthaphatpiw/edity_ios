import SwiftUI

/// What was said about this version, by the moment of the clip; the rounds before it folded away.
struct ReviewComments: View {
    let desk: ReviewDesk
    let owner: Bool
    @State private var old = false

    var body: some View {
        Card(spacing: 4) {
            HStack(spacing: 8) { Text("คอมเมนต์").font(.app(.heading, .semibold)).foregroundStyle(.ink); if !desk.current.isEmpty { Text("\(desk.current.count)").font(.app(.heading, .medium)).monospacedDigit().foregroundStyle(.ink2) } }.accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
            if desk.current.isEmpty { Text(desk.canWrite ? "หยุดคลิปตรงจุดที่อยากพูดถึง แล้วพิมพ์ด้านล่าง" : "ไม่มีคอมเมนต์ในรอบนี้").font(.app(.small)).foregroundStyle(.ink2).padding(.vertical, 6) }
            Rows(desk.current) { row($0) }
            if !desk.earlier.isEmpty { Hairline(); Folded("คอมเมนต์รอบก่อน \(desk.earlier.count)", open: $old) { Rows(desk.earlier) { row($0) } } }
        }
    }

    private func row(_ c: ReviewComment) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Button(Fmt.clock(c.timeSec)) { desk.seek(c.timeSec) }.buttonStyle(PillStyle(kind: .sky, small: true)).monospacedDigit().fixedSize().accessibilityLabel("ไปที่ \(Fmt.clock(c.timeSec))")
            VStack(alignment: .leading, spacing: 3) {
                Text(c.text).font(.app(.body)).foregroundStyle(c.resolved ? .ink2 : .ink).textSelection(.enabled)
                FactLine(c.authorName + (c.authorRole == "owner" ? " (เจ้าของคลิป)" : ""), Labels.reviewTags.has(c.tag) ? Labels.reviewTags[c.tag] : nil, c.resolved ? "แก้แล้ว" : nil)
            }
            .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8)
            if owner, c.authorRole == "client" {
                Button { Task { await desk.tick(c) } } label: { Image(systemName: "checkmark").font(.system(size: 15, weight: .bold)).foregroundStyle(c.resolved ? .good : .muted).frame(width: 44, height: 44).background(c.resolved ? Color.goodTint : .n100, in: .circle) }
                    .buttonStyle(Press()).accessibilityLabel("แก้แล้ว").accessibilityAddTraits(c.resolved ? .isSelected : [])
            }
        }
        .padding(.vertical, 12)
    }
}

/// One line to write in. The moment being talked about stands still while typing.
struct CommentBar: View {
    let desk: ReviewDesk
    let owner: Bool
    var writing: FocusState<Bool>.Binding
    @State private var text = ""
    @State private var tag = ""
    @State private var time: Double?
    @State private var name = ReviewDesk.name
    @State private var busy = false
    @State private var session = Session.shared
    private var when: Double { time ?? desk.now }
    private var ready: Bool { !text.trimmed.isEmpty && (session.signedIn || !name.trimmed.isEmpty) && !busy }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if writing.wrappedValue || !text.isEmpty {
                HStack(spacing: 8) {
                    Duo(.chat, 20)
                    Text("ที่วินาที \(Text(Fmt.clock(when)).font(.app(.small, .semibold)))").font(.app(.small)).monospacedDigit().foregroundStyle(.ink)
                    Spacer(minLength: 0)
                    if time != nil { TextLink("ใช้ตำแหน่งที่เล่นอยู่") { time = nil } }
                }
                if !owner { ChipRow { ForEach(Labels.reviewTags.items) { t in Chip(t.label, on: tag == t.id) { tag = tag == t.id ? "" : t.id } } } }
                if !session.signedIn { TextInput("", text: $name, prompt: "ชื่อของคุณ", limit: 60).textContentType(.name) }
            }
            HStack(alignment: .bottom, spacing: 8) {
                TextField("", text: $text, prompt: Text("ปักคอมเมนต์ที่ \(Fmt.clock(when))").foregroundStyle(.muted), axis: .vertical)
                    .lineLimit(1...4).focused(writing).font(.app(.body)).foregroundStyle(.ink).tint(.skyDeep)
                    .padding(.horizontal, 18).padding(.vertical, 12).frame(minHeight: 48).background(.white, in: .rect(cornerRadius: 24, style: .continuous)).typedBox(24).lift()
                    .accessibilityLabel("คอมเมนต์ที่วินาที \(Fmt.clock(when))")
                    .onChange(of: text) { _, t in if t.count > 600 { text = String(t.prefix(600)) } }
                Button(action: send) {
                    ZStack { if busy { ProgressView().tint(.white) } else { Image(systemName: "arrow.up").font(.system(size: 18, weight: .bold)).foregroundStyle(.white) } }.frame(width: 48, height: 48).background(ready || busy ? Color.ink : .n400, in: .circle)
                }
                .buttonStyle(Press()).disabled(!ready).accessibilityLabel("ปักคอมเมนต์")
            }
        }
        .onChange(of: writing.wrappedValue) { _, on in if on { desk.stop(); if time == nil { time = (desk.now * 10).rounded() / 10 } } else if text.isEmpty { time = nil } }
    }

    private func send() {
        busy = true
        Task {
            defer { busy = false }
            do {
                try await desk.pin(text.trimmed, at: when, tag: tag, name: name.trimmed)
                text = ""; tag = ""; time = nil
                Haptic.done()
                writing.wrappedValue = false
            } catch { Problem.show(error) }
        }
    }
}
