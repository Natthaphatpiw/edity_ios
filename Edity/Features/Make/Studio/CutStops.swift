import SwiftUI

/// the AI needs an account; the clips wait here
struct CutNeedsAccount: View {
    @State private var cut = Cut.shared
    var body: some View {
        CutStage {
            StageWords("เข้าสู่ระบบก่อนให้ Edity ตัดคลิป", "งานที่ AI ทำใช้เครดิตของบัญชี" + (AI.shared.bonus.map { " สมัครใหม่ได้ \($0) เครดิตฟรี" } ?? " สมัครใหม่ได้เครดิตฟรี") + (clips > 0 && cut.file == nil ? " คลิปที่เลือกไว้ \(clips) ไฟล์ยังอยู่ครบ เข้าสู่ระบบแล้วเริ่มตัดต่อทันที" : ""))
            VStack(spacing: 10) {
                Button("เข้าสู่ระบบหรือสมัครฟรี") { Router.shared.signIn { cut.again() } }.buttonStyle(.inkLarge)
                if cut.file == nil { Button("ตัดต่อเองใน Editor") { CutDesk.shared.byHand() }.buttonStyle(.lineLarge) }
            }
            Text("ตัดต่อเองและใช้เทมเพลตได้โดยไม่ต้องมีบัญชี").font(.app(.small)).foregroundStyle(.ink2).frame(maxWidth: .infinity).multilineTextAlignment(.center)
            BackToClip()
        }
    }
    private var clips: Int { cut.order?.clips.count ?? 0 }
}

/// Out of credits, or the account is paused: what still works, and the free look at the first seconds.
struct CutNeedsCredits: View {
    private struct Free: Decodable { var available: Bool?; var nextAt: String? }
    @State private var cut = Cut.shared
    @State private var session = Session.shared
    @State private var config = AppConfig.shared
    @State private var free: Free?

    private var waiting: Bool { cut.file == nil }
    private var typical: Int? { AI.shared.status?.credits?.typical?.clip.map(Int.init) }

    var body: some View {
        CutStage(mascot: 190) {
            if session.user?.status == "suspended" {
                StageWords("บัญชีนี้ถูกพักการใช้ AI", "ติดต่อทีม Edity เพื่อเปิดใช้อีกครั้ง ระหว่างนี้ตัดต่อเองและใช้เทมเพลตได้ตามปกติ")
                if waiting { Button("ตัดต่อเองใน Editor") { CutDesk.shared.byHand() }.buttonStyle(.inkLarge) }
            } else {
                let have = Fmt.number(max(0, session.user?.credits ?? 0))
                StageWords("เครดิตไม่พอสำหรับคลิปนี้", (typical.map { "คลิปหนึ่งใช้ราว \($0) เครดิต ตอนนี้มี \(have) เครดิต" } ?? "ตอนนี้มี \(have) เครดิต") + (waiting ? " คลิปที่เลือกไว้ยังอยู่ครบ" : " งานที่ทำไว้ยังอยู่ครบ"))
                VStack(spacing: 10) {
                    if config.digitalSales { Button(waiting ? "เติมเครดิตแล้วตัดต่อเลย" : "เติมเครดิต") { Router.shared.sheet = .topUp }.buttonStyle(.inkLarge) }
                    if waiting { Button("ตัดต่อเองใน Editor ไม่ใช้เครดิต") { CutDesk.shared.byHand() }.buttonStyle(config.digitalSales ? .lineLarge : .inkLarge) }
                }
                if waiting, free?.available == true {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("ขอดูก่อนได้ 15 วินาทีแรก ไม่คิดเงิน").font(.app(.body, .medium)).foregroundStyle(.ink)
                        Text("Edity ตัดช่วงต้นของคลิปให้ดู มีลายน้ำ ถ้าชอบค่อยเติมเครดิตแล้วตัดทั้งคลิป").font(.app(.small)).foregroundStyle(.ink)
                        Button("ดูตัวอย่างฟรี") { if let o = cut.order { cut.start(o, preview: true) } }.buttonStyle(.line).environment(\.inCard, false).fixedSize().padding(.top, 8)
                    }
                    .padding(16).frame(maxWidth: .infinity, alignment: .leading).background(.noteSky, in: .rect(cornerRadius: Metrics.innerRadius, style: .continuous))
                } else if waiting, free?.available == false, let next = free?.nextAt {
                    Text("ใช้ตัวอย่างฟรีไปแล้ว ดูตัวอย่างฟรีได้อีกครั้งวันที่ \(Fmt.thai(next))").font(.app(.small)).foregroundStyle(.ink2)
                }
                if let no = cut.refused { Note(no, .bad) }
            }
            BackToClip()
        }
        .task(id: session.user?.credits) {
            // topped up in the meantime: the clip goes on by itself
            if let c = session.user?.credits, let first, c > first, c > 0, cut.phase == .credits { cut.again(); return }
            first = session.user?.credits
            if waiting { free = try? await API.get("/v1/ai/preview") }
        }
        .onPaid(.credits) { await session.refresh(); if cut.phase == .credits { cut.again() } }
    }
    @State private var first: Double?
}

struct CutFailed: View {
    let why: String
    @State private var cut = Cut.shared
    var body: some View {
        CutStage {
            StageWords(cut.paused ? HeldState.offline.title : "ตัดคลิปไม่สำเร็จ", cut.keeping ? (cut.paused ? HeldState.offline : .failed(why)).line : nil)
            Note(why, .bad)
            VStack(spacing: 10) {
                Button("ลองอีกครั้ง") { cut.again() }.buttonStyle(.inkLarge)
                if cut.file == nil { Button("ตัดต่อเองใน Editor") { CutDesk.shared.byHand() }.buttonStyle(.lineLarge) }
            }
            BackToClip()
        }
    }
}

/// the server let go of what it had for this clip: going on costs credits again, so it is asked first
struct CutExpired: View {
    @State private var cut = Cut.shared
    var body: some View {
        CutStage {
            StageWords(HeldState.expired.title, HeldState.expired.line)
            VStack(spacing: 10) {
                Button("ทำต่อด้วยเครดิตใหม่") { cut.startOver() }.buttonStyle(.inkLarge)
                if cut.file == nil { Button("ตัดต่อเองใน Editor") { CutDesk.shared.byHand() }.buttonStyle(.lineLarge) }
            }
            BackToClip()
        }
    }
}

struct StageWords: View {
    let title: String
    let text: String?
    init(_ title: String, _ text: String?) { self.title = title; self.text = text }
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.app(.title, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
            if let text { Text(text).font(.app(.small)).foregroundStyle(.ink2) }
        }
    }
}

/// back to the finished clip when there is one, else to the desk with the files still on it
private struct BackToClip: View {
    var body: some View {
        Button(Cut.shared.file == nil ? "กลับไปเลือกไฟล์" : "กลับไปที่คลิป") { Cut.shared.stepBack() }
            .buttonStyle(QuietButton(wide: true))
    }
}
