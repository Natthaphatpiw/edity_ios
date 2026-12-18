import SwiftUI

/// Every project of this person: open one, start one, delete one, and choose which keep their files in the account.
struct ProjectList: View {
    let model: EditorModel
    @State private var projects = Projects.shared
    @State private var dropping: ProjectLine?
    @State private var opening: String?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var type

    private var sync: ProjectSync { projects.sync }
    private var sub: String {
        if !sync.on { return "เก็บอยู่ในเครื่องนี้" }
        return sync.max > 0 ? "อยู่ในบัญชี \(sync.cloud.count) จาก \(sync.max) โปรเจกต์" : "ซิงก์กับบัญชีของคุณ"
    }

    var body: some View {
        Screen("โปรเจกต์ของฉัน", sub: sub, closes: true, refresh: sync.on ? { await sync.round() } : nil) {
            let all = sync.lines(projects), open = all.first { $0.id == model.project.id }, others = all.filter { $0.id != open?.id }
            if !sync.on {
                Note("เข้าสู่ระบบแล้วโปรเจกต์ใหม่จะซิงก์เข้าบัญชี เปิดต่อบนมือถือหรือเครื่องอื่นได้")
                Button("เข้าสู่ระบบหรือสมัครฟรี", action: signIn).buttonStyle(.line)
            }
            if let open { OpenCard(model: model, line: open, sync: sync, plans: plans) }
            if !others.isEmpty {
                if open != nil { CardHead("โปรเจกต์อื่น").padding(.horizontal, 6) }
                Card(padding: 8, spacing: 0) {
                    ForEach(others) { p in
                        row(p)
                        if p.id != others.last?.id { Hairline() }
                    }
                }
            }
            if all.isEmpty { EmptyNote(.folder, "ยังไม่มีโปรเจกต์", "ใส่คลิปในห้องตัดต่อ แล้วงานจะเก็บไว้ให้เองที่นี่") }
            if sync.on { MobileSwitch() }
        } bottom: {
            Button("เริ่มโปรเจกต์ใหม่") {
                model.open(TimelineOps.create())
                dismiss()
            }
            .buttonStyle(.inkLarge)
        }
        .overlay(alignment: .top) { ToastView() }
        .onAppear { model.picture(); sync.look() }
        .task { await sync.round() }
        .task { await projects.held.look() }
        .sheet(item: $dropping) { p in
            AskPanel(title: "ลบโปรเจกต์นี้", text: "“\(p.name)” และไฟล์ที่ใช้ในโปรเจกต์นี้อย่างเดียวจะถูกลบ\(sync.kept(p.id) ? "จากบัญชีและทุกเครื่อง" : "จากเครื่องนี้") เอากลับมาไม่ได้", yes: "ลบโปรเจกต์", no: "เก็บไว้", hold: "กดค้างเพื่อลบโปรเจกต์") { withAnimation(.move) { drop(p) } }
        }
    }

    private func row(_ p: ProjectLine) -> some View {
        let s = sync.standing(p)
        return HStack(spacing: 0) {
            Button { take(p.id) } label: {
                HStack(spacing: 12) {
                    ProjectCover(data: p.cover)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(p.name.isEmpty ? "ยังไม่ตั้งชื่อ" : p.name).font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(type.isAccessibilitySize ? nil : 2)
                        Text("ยาว \(TimeScale.clock(p.duration)) แก้ล่าสุด \(Fmt.thai(p.changed, time: true))").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2)
                        if let h = projects.held.states[p.id] { Text(h.inList).font(.app(.small, .medium)).foregroundStyle(h.isTrouble ? .bad : .skyDeep) }
                        Text(opening == p.id ? "กำลังเปิด" : s.text).font(.app(.small, s.bad ? .medium : .regular)).monospacedDigit().foregroundStyle(s.bad && opening != p.id ? .bad : .ink2)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }
                .padding(8).contentShape(.rect)
            }
            .buttonStyle(Press()).disabled(opening != nil)
            Button { dropping = p } label: { Image(systemName: "trash").font(.fixed(16)).foregroundStyle(.bad).frame(width: Metrics.touch, height: Metrics.touch).contentShape(.rect) }.buttonStyle(Press()).accessibilityLabel("ลบ \(p.name)")
        }
    }

    private func take(_ id: String) {
        opening = id
        Task {
            do {
                let p = try await sync.project(id)
                guard projects === Projects.shared else { return }
                model.open(p)
                dismiss()
            } catch { Problem.show(error) }
            opening = nil
        }
    }

    private func drop(_ p: ProjectLine) {
        // the open one closes first, so that it is not saved again
        if p.id == model.project.id { model.forget() }
        sync.delete(p.id)
    }

    /// The list and the room close: a sheet can only rise from what is on top. What is open now stays on this phone.
    private func signIn() {
        dismiss()
        Router.shared.cover = nil
        Task {
            try? await Task.sleep(for: .milliseconds(600))
            Router.shared.signIn { Router.shared.cover = .editor(.last) }
        }
    }
    private func plans() {
        dismiss()
        Router.shared.cover = nil
        Router.shared.go(.hubPlan)
    }
}

/// The project on screen: its name, how it stands, and whether its footage goes to the account too.
private struct OpenCard: View {
    let model: EditorModel
    let line: ProjectLine
    let sync: ProjectSync
    let plans: () -> Void
    @State private var name = ""
    @State private var bytes = 0.0

    var body: some View {
        let s = sync.standing(line), size = bytes > 0 ? " \(Fmt.bytes(bytes))" : ""
        Card {
            HStack(spacing: 12) {
                ProjectCover(data: line.cover)
                VStack(alignment: .leading, spacing: 2) {
                    Text("โปรเจกต์ที่เปิดอยู่").font(.app(.small)).foregroundStyle(.ink2)
                    Text("ยาว \(TimeScale.clock(line.duration))").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2)
                    if sync.moving[line.id] == nil { Text(s.text).font(.app(.small, s.bad ? .medium : .regular)).foregroundStyle(s.bad ? .bad : .ink2) }
                }
                Spacer(minLength: 0)
            }
            TextInput("ชื่อโปรเจกต์", text: $name, limit: 80)
            if let m = sync.moving[line.id] { ProgressLine(m.to == .account ? "กำลังอัปโหลดไฟล์เข้าบัญชี" : "กำลังโหลดไฟล์จากบัญชี", m.part) }
            if line.stay == .plan || line.stay == .storage, AppConfig.shared.digitalSales { TextLink("ดูแพ็กเกจที่เก็บได้มากกว่านี้", action: plans) }
            if sync.on, line.files > 0, line.stay != .plan, line.stay != .big {
                Hairline()
                SwitchRow("เก็บไฟล์บนคลาวด์", sub: line.keepFiles ? "วิดีโอ รูป และเสียง\(size) เปิดต่อบนเครื่องอื่นได้ครบ นับในพื้นที่ของบัญชี" : "ซิงก์เฉพาะไทม์ไลน์ เครื่องอื่นต้องเลือกไฟล์ใส่เอง\(size.isEmpty ? "" : " ไฟล์รวม\(size)")", on: Binding { line.keepFiles } set: { sync.keepFiles(line.id, $0) })
            }
        }
        .onAppear { name = model.project.name }
        .onChange(of: name) { model.rename(name) }
        // a copy that was split off, or a name another device gave it
        .onChange(of: model.project.name) { if model.project.name != name.trimmingCharacters(in: .whitespacesAndNewlines) { name = model.project.name } }
        .task(id: line.gaps) {
            let ids = Set(model.project.ownFiles)
            bytes = await Task.detached { Projects.bytes(of: ids) }.value
        }
    }
}

private struct ProjectCover: View {
    let data: Data?
    var body: some View {
        Color.n100.overlay { if let data, let i = UIImage(data: data) { Image(uiImage: i).resizable().scaledToFill() } else { Duo(.scissors, 22).opacity(0.5) } }
            .frame(width: 52, height: 68).clipShape(.rect(cornerRadius: 12, style: .continuous)).accessibilityHidden(true)
    }
}

/// footage waits for Wi-Fi unless the person lets it use mobile data
private struct MobileSwitch: View {
    @State private var net = Net.shared
    var body: some View {
        Card { SwitchRow("ซิงก์ผ่านเน็ตมือถือด้วย", sub: net.mobile ? "ไฟล์วิดีโอ รูป และเสียงใช้เน็ตมือถือได้" : "ไฟล์วิดีโอ รูป และเสียงรอ Wi-Fi ส่วนไทม์ไลน์ซิงก์ตลอด", on: $net.mobile) }
    }
}
