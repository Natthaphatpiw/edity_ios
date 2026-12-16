import SwiftUI

/// What Edity asks before it cuts: one question open at a time, the others folded to their answer. Every one starts on the recommended choice.
struct CutAsking: View {
    @Bindable var q: CutQuestions
    @State private var open: String?
    @State private var seen: Set<String> = []
    @State private var noting = false
    @State private var scrolled = false
    @Environment(\.dismiss) private var dismiss

    private var shown: [ClarifyQuestion] { q.shown }
    private var onlyNames: Bool { q.ask.questions.isEmpty && !q.products.isEmpty }
    private var at: Int { shown.firstIndex { $0.id == open } ?? 0 }

    var body: some View {
        ScrollViewReader { to in
            ScrollView {
                VStack(spacing: 0) {
                    MascotTop(words: onlyNames ? "ตรวจชื่อสินค้าก่อนตัด" : "ขอถามก่อนตัด \(shown.count) ข้อ")
                    VStack(alignment: .leading, spacing: 18) {
                        Text(intro).font(.app(.body)).foregroundStyle(.ink2)
                        if !shown.isEmpty { questions(to) }
                        if !q.products.isEmpty { ProductNames(products: $q.products) }
                        if !q.summary.isEmpty {
                            VStack(alignment: .leading, spacing: 3) { Text("คลิปของคุณ").font(.app(.small, .medium)).foregroundStyle(.ink); Text(q.summary).font(.app(.small)).foregroundStyle(.ink2) }.plate()
                        }
                        if noting { TextInput("หมายเหตุเพิ่มเติม", text: $q.note, prompt: "เช่น เน้นคำว่าราคาหลักร้อยให้ชัด หรือไม่ต้องใส่เพลงเลย", lines: 1...4) }
                        else { TextLink("เพิ่มหมายเหตุเพิ่มเติม (ไม่บังคับ)") { withAnimation(.move) { noting = true } } }
                        VStack(spacing: 10) {
                            Button("ข้าม ใช้ค่าแนะนำ") { Cut.shared.reply(q.skipped) }.buttonStyle(.lineLarge)
                            Button("ยกเลิก") { Cut.shared.cancel() }.buttonStyle(QuietButton(wide: true))
                        }
                    }
                    .frame(maxWidth: Metrics.column, alignment: .leading)
                    .padding(.horizontal, Metrics.gutter + 2).padding(.top, 22).padding(.bottom, 28).frame(maxWidth: .infinity)
                    .environment(\.inCard, true)
                    .background { UnevenRoundedRectangle(topLeadingRadius: 34, topTrailingRadius: 34, style: .continuous).fill(.white).padding(.bottom, -900) }
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 6 } action: { _, now in scrolled = now }
        .safeAreaInset(edge: .top, spacing: 0) { HStack { Spacer(); RoundButton("xmark", "ปิด") { dismiss() } }.padding(.horizontal, Metrics.gutter).padding(.vertical, 6).background { TopFade(on: scrolled, tall: true) } }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button("ยืนยันและเริ่มตัดต่อ") { Cut.shared.reply(q.reply) }.buttonStyle(.inkLarge)
                .frame(maxWidth: Metrics.column).padding(.horizontal, Metrics.gutter).padding(.top, 14).padding(.bottom, 8).frame(maxWidth: .infinity)
                .background { LinearGradient(stops: [.init(color: .white.opacity(0), location: 0), .init(color: .white, location: 0.22), .init(color: .white, location: 1)], startPoint: .top, endPoint: .bottom).ignoresSafeArea() }
        }
        .background { SkyTop(tall: true) }
        .onAppear { if open == nil { open = q.ask.questions.first?.id } }
    }

    private var intro: String {
        if onlyNames { return "ชื่อเหล่านี้จะขึ้นบนคลิป แก้ให้ถูกก่อนได้เลย ถ้าถูกแล้วกดเริ่มตัดต่อ" }
        let t = withoutPictographs(q.ask.intro)
        return t.isEmpty ? "ปรับแต่งสไตล์ที่ต้องการแล้วกดเริ่มได้เลย" : t
    }

    private func questions(_ to: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Text(open == nil ? "\(shown.count) ข้อ" : "ข้อ \(at + 1) จาก \(shown.count)").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2)
                Meter(open == nil ? 1 : Double(at + 1) / Double(max(1, shown.count)), height: 6)
            }
            ForEach(Array(shown.enumerated()), id: \.element.id) { i, one in
                QuestionRow(q: q, one: one, number: i + 1, open: open == one.id, seen: seen.contains(one.id), next: i < shown.count - 1 ? { turn(to: shown[i + 1].id, to) } : nil) { turn(to: open == one.id ? nil : one.id, to) }.id(one.id)
            }
        }
    }

    private func turn(to id: String?, _ view: ScrollViewProxy) {
        if let open { seen.insert(open) }
        withAnimation(.move) { open = id }
        // the rows above fold away: keep the one that was asked for in view
        if let id { Task { try? await Task.sleep(for: .milliseconds(260)); withAnimation(.move) { view.scrollTo(id, anchor: .top) } } }
    }
}

private struct QuestionRow: View {
    let q: CutQuestions
    let one: ClarifyQuestion
    let number: Int
    let open: Bool, seen: Bool
    let next: (() -> Void)?
    let press: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Button(action: press) {
                HStack(alignment: open ? .top : .center, spacing: 12) {
                    Group { if seen, !open { Image(systemName: "checkmark").font(.system(size: 12, weight: .heavy)) } else { Text("\(number)").font(.app(.small, .semibold)) } }
                        .foregroundStyle(open || !seen ? .white : .skyInk).frame(width: 30, height: 30).background(open || !seen ? Color.ink : .noteSky, in: .rect(cornerRadius: 9, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(withoutPictographs(one.question)).font(.app(open ? .lead : .body, open ? .semibold : .medium)).foregroundStyle(.ink)
                        if !open { Text(q.said(one)).font(.app(.small)).foregroundStyle(.ink2).lineLimit(1) }
                        if open, !one.hint.isEmpty { Text(withoutPictographs(one.hint)).font(.app(.small)).foregroundStyle(.ink2) }
                        if open, one.inputType == .multi { Text("เลือกได้หลายข้อ").font(.app(.small, .medium)).foregroundStyle(.skyDeep) }
                    }
                    .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                    if !open { Image(systemName: "chevron.down").font(.system(size: 13, weight: .semibold)).foregroundStyle(.n400) }
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain).accessibilityHint(open ? "" : "เปิดคำถาม")
            if open {
                QuestionControl(q: q, one: one)
                if let next { Button("ข้อต่อไป", action: next).buttonStyle(.line).environment(\.inCard, false) }
            }
        }
        .padding(14).frame(minHeight: 56).frame(maxWidth: .infinity, alignment: .leading)
        .background(.n100, in: .rect(cornerRadius: Metrics.innerRadius, style: .continuous))
        .environment(\.inCard, false)
    }
}

/// The names the AI read from the packaging. They go on screen, so they are put right first.
private struct ProductNames: View {
    @Binding var products: [ConfirmProduct]
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("ชื่อสินค้าที่ AI อ่านได้").font(.app(.lead, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                Text("แก้ชื่อแบรนด์ ชื่อรุ่น หรือเบอร์สีให้ตรงกับของจริง ชื่อที่นี่คือชื่อที่จะขึ้นบนคลิป").font(.app(.small)).foregroundStyle(.ink2)
            }
            ForEach($products, id: \.key) { $p in
                VStack(alignment: .leading, spacing: 8) {
                    TextInput("", text: $p.brand, prompt: "แบรนด์", limit: 60)
                    TextInput("", text: $p.name, prompt: "ชื่อรุ่น เบอร์สี", limit: 100)
                    Text("นาที \(Fmt.clock(p.at))").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2)
                    let b = TypedAccents.fix(p.brand), n = TypedAccents.fix(p.name)
                    if !(b.pairs + n.pairs).isEmpty { Button("เปลี่ยน \(TypedAccents.label(b.pairs + n.pairs))") { p.brand = b.result; p.name = n.result }.buttonStyle(.lineSmall) }
                }
                if p.key != products.last?.key { Hairline() }
            }
        }
    }
}
