import SwiftUI

/// What to do next in words, with what belongs to it: the agreement to read, a parcel number, the checklist of a draft, what there is to take home.
/// Its main button stands at the foot of the screen.
struct OrderStepCard: View {
    let desk: OrderDesk
    let d: OrderRoom

    var body: some View {
        // the 72 hours run while one reads
        TimelineView(.periodic(from: .now, by: 30)) { time in
            let o = d.order, s = OrderStep.of(d, checking: desk.checking, skipsParcel: desk.skipsParcel, now: time.date)
            Card(.sky) {
                Text(s.title).font(.app(.heading, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                if let t = s.text, !t.isEmpty { Text(t).font(.app(.body)).foregroundStyle(.n700) }
                if let q = s.quote, !q.isEmpty { slip(q) }
                if let what = s.removed { RemovedNote(what) }
                if let t = s.terms, !t.isEmpty { slip(t, step: .small) }
                if let w = s.warning { Note(w, .warn) }
                if o.status == .inProgress || o.status == .revisionRequested, d.canCreator, let no = o.trackingNo, !no.isEmpty, (o.productReceivedAt ?? "").isEmpty { ParcelNumber(o: o) }
                if o.status == .draftSubmitted, d.isBuyer { DraftChecklist(d: d) }
                if o.status == .completed, d.isBuyer { OrderResults(desk: desk, d: d) }
                if !s.links.isEmpty { Flow(spacing: 8) { ForEach(s.links, id: \.self) { b in Button(b.title) { Task { do { try await desk.press(b.act) } catch { Problem.show(error) } } }.buttonStyle(.line) } } }
                if let t = desk.stale { Note("หน้านี้อาจไม่ใช่ข้อมูลล่าสุด \(t)", .bad) }
            }
        }
    }

    private func slip(_ t: String, step: TypeStep = .body) -> some View {
        Text(t).font(.app(step)).foregroundStyle(.ink).lineSpacing(3).textSelection(.enabled).padding(14).frame(maxWidth: .infinity, alignment: .leading).background(.white, in: .rect(cornerRadius: Metrics.innerRadius, style: .continuous))
    }
}

struct ParcelNumber: View {
    let o: Order
    var body: some View {
        Beside(spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                if let c = o.carrier, !c.isEmpty { Text(c).font(.app(.small)).foregroundStyle(.ink2) }
                Text(o.trackingNo ?? "").font(.app(.body, .semibold)).monospacedDigit().foregroundStyle(.ink).textSelection(.enabled)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button("คัดลอก", systemImage: "doc.on.doc") { copy(o.trackingNo ?? "", "คัดลอกเลขพัสดุแล้ว") }.buttonStyle(.lineSmall).accessibilityLabel("คัดลอกเลขพัสดุ")
        }
        .padding(14).background(.white, in: .rect(cornerRadius: Metrics.innerRadius, style: .continuous))
    }
}

/// five things worth looking at while the draft plays; a memory aid, nothing is kept
private struct DraftChecklist: View {
    let d: OrderRoom
    @State private var open = false
    @State private var done: Set<Int> = []
    private var checks: [String] {
        let o = d.order, b = d.brief?.structured ?? StructuredBrief()
        return ["ชื่อสินค้า ราคา และข้อมูลถูกต้อง",
                b.sellingPoints.isEmpty ? "พูดถึงจุดขายที่อยากให้พูดครบ" : "พูดครบ: \(b.sellingPoints.joined(separator: ", "))",
                b.bannedClaims.isEmpty ? "ไม่มีคำอ้างเกินจริง" : "ไม่มีคำที่ห้าม: \(b.bannedClaims.joined(separator: ", "))",
                b.mustShow.isEmpty ? "เห็นสินค้าชัด ภาพและเสียงฟังรู้เรื่อง" : "เห็นในคลิป: \(b.mustShow)",
                o.deliverables.isEmpty ? "จำนวนคลิปครบตามที่ตกลง" : "ครบตามที่ตกลง: \(o.deliverables.joined(separator: ", "))"]
    }
    var body: some View {
        Folded("เช็ก 5 ข้อนี้ระหว่างดู", sub: "ช่วยจำ ไม่บังคับ", open: $open) {
            VStack(spacing: 0) { ForEach(checks.indices, id: \.self) { i in TickRow(checks[i], on: Binding { done.contains(i) } set: { if $0 { done.insert(i) } else { done.remove(i) } }) } }
        }
    }
}

/// a line that is ticked off
struct TickRow: View {
    let title: String
    @Binding var on: Bool
    init(_ title: String, on: Binding<Bool>) { self.title = title; _on = on }
    var body: some View {
        Button { Haptic.pick(); on.toggle() } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.system(size: 22)).foregroundStyle(on ? .ink : .muted)
                Text(title).font(.app(.body)).foregroundStyle(.ink).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 10).frame(minHeight: Metrics.touch).contentShape(.rect)
        }
        .buttonStyle(RowPress()).accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// A heading that opens what is under it.
struct Folded<Content: View>: View {
    let title: String
    var sub: String?
    @Binding var open: Bool
    @ViewBuilder var content: Content
    init(_ title: String, sub: String? = nil, open: Binding<Bool>, @ViewBuilder content: () -> Content) { self.title = title; self.sub = sub; _open = open; self.content = content() }
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Button { withAnimation(.move) { open.toggle() } } label: {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(title).font(.app(.body, .medium)).foregroundStyle(.ink)
                        if let sub { Text(sub).font(.app(.small)).foregroundStyle(.ink2) }
                    }
                    .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.down").font(.system(size: 14, weight: .semibold)).foregroundStyle(.n400).rotationEffect(.degrees(open ? 180 : 0)).accessibilityHidden(true)
                }
                .frame(minHeight: Metrics.touch).contentShape(.rect)
            }
            .buttonStyle(RowPress()).accessibilityValue(open ? "เปิดอยู่" : "ปิดอยู่")
            if open { content }
        }
    }
}

/// what the buyer takes home once it is over
private struct OrderResults: View {
    let desk: OrderDesk
    let d: OrderRoom
    @State private var paper: ShareThing?

    var body: some View {
        let o = d.order
        VStack(spacing: 0) {
            if let p = o.post { line("โพสต์จริง", "แชร์ลิงก์หรือฝังในหน้าร้านได้") { Button("เปิดโพสต์") { desk.show(p) }.buttonStyle(.lineSmall) } }
            if let t = o.reviewToken, !t.isEmpty {
                line("ไฟล์คลิปฉบับจริง", (o.sparkAdsDays ?? 0) > 0 && !o.needsSpark ? "ไม่มีลายน้ำ \(adRights(o.sparkAdsDays))" : "ไม่มีลายน้ำ ดาวน์โหลดได้ในห้องตรวจ") { Button("เปิดห้องตรวจ") { Router.shared.go(.review(token: t)) }.buttonStyle(.lineSmall) }
            }
            if o.needsSpark {
                line("ยิงแอดจากโพสต์ของครีเอเตอร์", o.missesSpark ? "ครีเอเตอร์ยังไม่ได้ส่งรหัส" + o.tip(" ทักขอในแชตได้") : "\(adRights(o.sparkAdsDays)) วางรหัสนี้ใน TikTok Ads Manager") { if let c = o.sparkCode, !c.isEmpty { Button("คัดลอกรหัส") { copy(c, "คัดลอกรหัสแล้ว") }.buttonStyle(.lineSmall) } }
            }
            if o.editableHandoff == true {
                line("แก้คลิปเองใน Edity", o.editableProject == nil ? "ครีเอเตอร์ยังไม่ได้แนบโปรเจกต์" + o.tip(" ทักขอในแชตได้") : "เปลี่ยนข้อความ ราคา หรือช่วงเปิดคลิปได้") { EmptyView() }
                if let raw = o.editableProject { OpenProject(raw: raw).padding(.bottom, 12) }
            }
            line("หลักฐานการชำระเงิน", (o.taxInvoiceNo ?? "").isEmpty ? "ยอดและรายการของงานนี้เป็นไฟล์ PDF" : "ใบกำกับภาษีเลขที่ \(o.taxInvoiceNo!)") { Button("บันทึก PDF") { if let u = OrderPaper.make(d) { paper = ShareThing(u) } else { Toast.show("สร้างไฟล์ไม่สำเร็จ ลองอีกครั้ง", .bad) } }.buttonStyle(.lineSmall) }
        }
        .padding(.horizontal, 14).padding(.vertical, 4).background(.white, in: .rect(cornerRadius: Metrics.innerRadius, style: .continuous))
        .environment(\.inCard, true)
        .shares($paper)
    }
    private func line(_ title: String, _ sub: String, @ViewBuilder _ button: () -> some View) -> some View { Row(title, sub: sub, trailing: button) }
}
