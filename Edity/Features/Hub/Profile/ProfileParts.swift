import SwiftUI

/// name, picture, address and introduction, with an AI draft to pick from
struct ProfileIdentity: View {
    @Binding var f: ProfileDraft
    @State private var draft: Coach?
    private var written: Int { f.bio.trimmingCharacters(in: .whitespacesAndNewlines).count }

    var body: some View {
        FormCard("ตัวตน", sub: "ชื่อ รูป และคำแนะนำตัวสั้น ๆ ที่ขึ้นบนสุดของโปรไฟล์") {
            PictureInput("ใส่รูปโปรไฟล์", address: $f.avatar, shape: .round)
            TextInput("ชื่อที่ใช้ในวงการ", text: $f.name, help: "ชื่อช่องหรือชื่อที่คนดูรู้จัก", limit: 60).textContentType(.nickname)
            HandleInput(handle: $f.handle)
            TextInput("คำโปรย", text: $f.tagline, prompt: "เช่น รีวิวสกินแคร์ผิวแพ้ง่าย พูดตรง ไม่อวย", help: "บรรทัดเดียวใต้ชื่อ บอกว่าคุณทำคลิปแนวไหนให้ใครดู", lines: 1...3, limit: 80)
            TextInput("แนะนำตัว", text: $f.bio, help: "ทำคอนเทนต์แนวไหน จุดเด่นคืออะไร คนดูเป็นใคร รับงานแบบไหน", lines: 4...12, limit: 600) { written > 0 && written < 40 ? "อีก \(40 - written) ตัวอักษรถึงขั้นต่ำ" : nil }
            OfferBox("นึกไม่ออก ให้ AI ร่างคำโปรยและแนะนำตัวให้เลือก ใช้เครดิตตามจริง", button: draft == nil ? "ให้ AI ช่วยร่าง" : "ร่างใหม่", busy: "กำลังร่าง", action: write) {
                if let draft {
                    Hairline()
                    offered("คำโปรย", draft.tagline ?? "", 80, $f.tagline)
                    offered("แนะนำตัว", draft.bio ?? "", 600, $f.bio)
                }
            }
            TextInput("จังหวัดที่อยู่", text: $f.city, help: "มีผลกับงานที่ต้องไปถ่ายที่ร้านหรือรับของด่วน", limit: 60).textContentType(.addressState)
        }
    }

    @ViewBuilder private func offered(_ name: String, _ text: String, _ most: Int, _ field: Binding<String>) -> some View {
        let short = String(text.prefix(most)), used = field.wrappedValue == short
        if !text.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text(name).font(.app(.small)).foregroundStyle(.n700)
                Text(text).font(.app(.body)).foregroundStyle(.ink)
                Button(used ? "ใช้อยู่" : "ใช้ข้อความนี้") { Haptic.tap(); field.wrappedValue = short }.buttonStyle(.lineSmall).environment(\.inCard, false).disabled(used)
            }
        }
    }

    private func write() async throws {
        guard !f.categories.isEmpty else { throw APIError(status: 400, message: "เลือกหมวดที่ทำด้านล่างก่อน AI จะได้เขียนตรงกับแนวของคุณ") }
        do {
            let c = try await Coach.ask(niche: f.niche, followers: f.followers, avgViews: f.avgViews, style: f.style, useAi: true)
            withAnimation(.move) { draft = c }
        } catch where error.api?.outOfCredits == true { Router.shared.sheet = .topUp }
        await Session.shared.refresh()
    }
}

/// The name in the profile's address. Whether someone has it already is asked while typing, a moment after the last letter;
/// when the question gets no answer the field says nothing, since saving checks again.
private struct HandleInput: View {
    @Binding var handle: String
    @State private var answer: (of: String, ok: Bool, message: String?)?
    @State private var first: String?
    private struct Answer: Decodable { let ok: Bool; let message: String? }

    var body: some View {
        let known = answer.flatMap { $0.of == handle ? $0 : nil }
        TextInput("ชื่อลิงก์โปรไฟล์", text: Binding(get: { handle }, set: { handle = String($0.lowercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "." || $0 == "_") }.prefix(24)) }),
                  prompt: "a-z ตัวเลข จุด ขีดล่าง", help: (known?.ok == true ? "ชื่อนี้ใช้ได้ " : "") + "ลิงก์ของคุณ: edity/hire/creators/\(handle.isEmpty ? "ชื่อลิงก์" : handle)",
                  error: known?.ok == false ? known?.message : nil) { Check.handleProblem(handle) }
            .textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.asciiCapable)
            .onAppear { first = first ?? handle }
            .task(id: handle) {
                guard let first, handle != first, !handle.isEmpty, Check.handleProblem(handle) == nil else { return }
                try? await Task.sleep(for: .milliseconds(400))
                guard !Task.isCancelled, let a: Answer = try? await API.get("/v1/hub/handle", ["value": handle]), !Task.isCancelled else { return }
                answer = (handle, a.ok, a.message)
            }
    }
}

/// the channels with their numbers: pick one, its three fields open under it
struct ProfileChannels: View {
    @Binding var platforms: [PlatformStat]
    var body: some View {
        FormCard("ช่องทางและยอดผู้ติดตาม", sub: "เลือกช่องที่ลงงานจริง แล้วใส่ตัวเลขตามที่เห็นในช่อง นายจ้างเปิดลิงก์ไปเช็กได้ ตัวเลขที่ไม่ตรงทำให้เสียงานมากกว่าได้งาน") {
            ChipPicks(Labels.platforms, picked: Binding { platforms.map(\.platform) } set: { now in
                withAnimation(.move) { platforms = now.map { p in platforms.first { $0.platform == p } ?? PlatformStat(platform: p) } }
            })
            ForEach($platforms, id: \.platform) { $p in
                VStack(alignment: .leading, spacing: 14) {
                    Hairline()
                    HStack(spacing: 8) { PlatformMark(p.platform, 22); Text(Labels.platforms[p.platform]).font(.app(.lead, .semibold)).foregroundStyle(.ink) }
                    NumberInput("ผู้ติดตาม", value: $p.followers, unit: "คน")
                    NumberInput("ยอดดูเฉลี่ยต่อคลิป", value: $p.avgViews, unit: "ครั้ง")
                    TextInput("ลิงก์ช่อง", text: Binding(get: { p.url ?? "" }, set: { p.url = $0 }), prompt: "https://", limit: 200) { Check.linkProblem(p.url ?? "") }.keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                }
            }
        }
    }
}

/// a first price from Edity's formula, free
struct RateHelp: View {
    @Binding var f: ProfileDraft
    @State private var coach: Coach?
    @State private var from = (followers: 0.0, views: 0.0)
    var body: some View {
        OfferBox("ไม่แน่ใจว่าควรตั้งเท่าไร ให้ Edity ประเมินจากผู้ติดตามและยอดดูที่กรอกไว้ ไม่ใช้เครดิต", button: coach == nil ? "ช่วยประเมินราคา" : "ประเมินใหม่", busy: "กำลังคิดราคา", action: work) {
            if let r = coach?.rateCard {
                Hairline()
                Pair("รีวิวลงในช่องของคุณ", Fmt.baht(r.organic), strong: true)
                Pair("ทำคลิปให้แบรนด์ลงเอง", Fmt.baht(r.ugc), strong: true)
                Pair("คลิปเดียว ช่วงเปิด 3 แบบ", Fmt.baht(r.threeHooksBundle), strong: true)
                Pair("เพิ่มสิทธิ์ยิงโฆษณา 30 วัน", "+" + Fmt.baht(r.sparkAds30d), strong: true)
                Button(f.rateFrom == r.ugc ? "ใช้ราคานี้อยู่" : "ใช้ \(Fmt.baht(r.ugc)) เป็นราคาเริ่มต้น") { Haptic.tap(); f.rateFrom = r.ugc }.buttonStyle(.lineSmall).environment(\.inCard, false).disabled(f.rateFrom == r.ugc)
                Text("คิดจากผู้ติดตาม \(Fmt.number(from.followers)) คน ยอดดู \(Fmt.number(from.views)) ครั้ง \(Coach.note)").font(.app(.small)).foregroundStyle(.n700)
            }
        }
    }
    private func work() async throws {
        let c = try await Coach.ask(niche: f.niche, followers: f.followers, avgViews: f.avgViews, style: f.style, useAi: false)
        from = (f.followers, f.avgViews)
        withAnimation(.move) { coach = c }
    }
}
