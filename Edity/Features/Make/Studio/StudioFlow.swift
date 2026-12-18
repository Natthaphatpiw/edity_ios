import SwiftUI

/// The studio over the whole screen: the desk, and the one clip being made. Closing it leaves the work running.
struct StudioFlow: View {
    let start: StudioStart
    @State private var cut = Cut.shared

    var body: some View {
        Group {
            switch cut.phase {
            case .idle: Composer(inCover: true)
            case .signIn: CutNeedsAccount()
            case .credits: CutNeedsCredits()
            case .failed(let why): CutFailed(why: why)
            case .expired: CutExpired()
            case .asking: if let q = cut.questions { CutAsking(q: q) }
            case .working, .rendering: if cut.file == nil { CuttingScreen() } else { CutResult() }
            case .done: CutResult()
            }
        }
        .transition(.opacity)
        .animation(.easeInOut(duration: 0.25), value: scene)
        .onAppear {
            guard start != StudioStart() else { return }
            if !cut.busy { cut.putAside() }
            CutDesk.shared.take(start)
        }
    }
    private var scene: Int { switch cut.phase { case .idle: 0; case .signIn: 1; case .credits: 2; case .failed: 3; case .asking: 4; case .working, .rendering: cut.file == nil ? 5 : 6; case .done: 6; case .expired: 7 } }
}

/// One subject under a big น้อง Edity: working, sign in, credits, what went wrong.
struct CutStage<Content: View>: View {
    var mascot: CGFloat = 220
    var closing = "ปิด"
    @ViewBuilder var content: Content
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var up = false
    @State private var card: CGFloat = 0

    var body: some View {
        GeometryReader { g in
            // the star gives way before a button leaves the screen
            let star = max(96, min(mascot, g.size.height * 0.32, g.size.height - card - 46))
            ScrollView {
                VStack(spacing: 14) {
                    Spacer(minLength: 0)
                    Image(.star).resizable().scaledToFit().frame(width: star).offset(y: up ? -5 : 5).accessibilityHidden(true)
                    Spacer(minLength: 0)
                    // its own height: sharing the page's height with the spacers cut sentences short
                    Card(padding: 22, spacing: 14) { content }.fixedSize(horizontal: false, vertical: true)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { card = $0 }
                }
                .frame(maxWidth: 520).padding(.horizontal, Metrics.gutter).padding(.bottom, 16)
                .frame(maxWidth: .infinity, minHeight: g.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .overlay(alignment: .topTrailing) { RoundButton("xmark", closing) { dismiss() }.padding(.horizontal, Metrics.gutter).padding(.vertical, 6) }
        .background { SkyTop(tall: true) }
        .onAppear { if !still { withAnimation(.easeInOut(duration: 1.8).repeatForever()) { up = true } } }
    }
}

struct CuttingScreen: View {
    @State private var cut = Cut.shared

    var body: some View {
        CutStage(closing: "ปิดหน้านี้ งานทำต่อ") {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text("กำลังตัดคลิปให้ \(Int(cut.shown * 100))%").font(.app(.title, .semibold)).monospacedDigit().foregroundStyle(.ink).accessibilityAddTraits([.isHeader, .updatesFrequently])
                    Spacer(minLength: 8)
                    TimelineView(.periodic(from: cut.startedAt, by: 1)) { t in Text(Fmt.clock(max(0, t.date.timeIntervalSince(cut.startedAt)))).font(.app(.small)).monospacedDigit().foregroundStyle(.ink2) }.accessibilityHidden(true)
                }
                Text(cut.resumed ? "ทำต่อจากที่ค้างไว้ ขั้นที่เสร็จแล้วไม่คิดเครดิตซ้ำ" : cut.keeping ? "ใช้เวลาราว 1 ถึง 3 นาที ถ้าปิดแอปไปก่อน เปิดใหม่แล้ว Edity ทำต่อให้" : "ใช้เวลาราว 1 ถึง 3 นาที ปิดหน้านี้ไปใช้ส่วนอื่นของแอปได้ แต่อย่าเพิ่งปิดแอป").font(.app(.small)).foregroundStyle(.ink2)
            }
            Meter(cut.shown, height: 12)
            VStack(alignment: .leading, spacing: 11) {
                ForEach(cut.lines) { l in
                    HStack(spacing: 12) {
                        mark(l.state)
                        Text(l.title).font(.app(.body, l.state == .waiting ? .regular : .medium)).foregroundStyle(l.state == .waiting ? .ink2 : .ink)
                    }
                    .accessibilityElement(children: .combine).accessibilityValue(l.state == .done ? "เสร็จแล้ว" : l.state == .running ? "กำลังทำ" : "รอ")
                }
            }
            .animation(.easeOut(duration: 0.2), value: cut.steps)
            TipCard(run: cut.run)
            Button("ยกเลิก") { cut.cancel() }.buttonStyle(.lineLarge)
        }
    }

    @ViewBuilder private func mark(_ s: CutLine.State) -> some View {
        switch s {
        case .done: Image(systemName: "checkmark").font(.system(size: 11, weight: .heavy)).foregroundStyle(.white).frame(width: 24, height: 24).background(.ink, in: .circle)
        case .running: ProgressView().controlSize(.small).tint(.ink).frame(width: 24, height: 24)
        case .waiting: Circle().fill(.n200).frame(width: 24, height: 24)
        }
    }
}
