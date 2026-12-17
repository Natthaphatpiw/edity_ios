import SwiftUI

/// The directory for whoever hires: packages or people, with the filters of /hire.
struct HirePane: View {
    @Bindable var board: HireBoard
    @State private var filtering = false

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.gap) {
            ChipRow {
                Chip("ทุกหมวด", on: board.filter.category.isEmpty) { board.filter.category = "" }
                ForEach(Labels.marketCategories.items) { c in Chip(shortCategory(c.label), on: board.filter.category == c.id) { board.filter.category = board.filter.category == c.id ? "" : c.id } }
            }
            head
            Load(board.list) { found in
                VStack(spacing: Metrics.gap) {
                    switch found {
                    case .services(let items, _): if items.isEmpty { nobody } else { LazyVStack(spacing: Metrics.gap) { ForEach(items) { ServiceTile(service: $0) } } }
                    case .people(let items, _): if items.isEmpty { nobody } else { CreatorListCard(creators: items) }
                    }
                }
            } skeleton: { CardBones(height: 200) }
            findWithAI
            SafePayNote()
        }
        .task(id: board.key) {
            guard board.list.value != nil else { return }
            try? await Task.sleep(for: .milliseconds(280))
            if !Task.isCancelled { await board.look() }
        }
        .task { await Fees.shared.load() }
        .sheet(isPresented: $filtering) { HireFilterPanel(board: board) }
    }

    private var head: some View {
        // one line where it fits; with large type the filter goes under the two names
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 18) { sides; Spacer(minLength: 0); filter }
            VStack(alignment: .leading, spacing: 6) { HStack(spacing: 18) { sides }; filter }.frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .leading, spacing: 0) { sides; filter }.frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 2)
    }

    @ViewBuilder private var sides: some View { side(.services, "แพ็กเกจ"); side(.people, "ครีเอเตอร์") }

    private var filter: some View {
        let n = board.filter.count(board.what)
        return Button { filtering = true } label: { MenuChip(title: n > 0 ? "ตัวกรอง \(n)" : "ตัวกรอง", on: n > 0) }.buttonStyle(Press()).accessibilityLabel(n > 0 ? "ตัวกรอง เลือกไว้ \(n) ข้อ" : "ตัวกรอง")
    }

    private func side(_ w: HireBoard.What, _ title: String) -> some View {
        let on = board.what == w
        return Button {
            guard !on else { return }
            Haptic.pick()
            // each side has its own ways to sort
            board.filter.sort = "recommended"; board.filter.minFollowers = 0; board.filter.maxPrice = 0
            board.list.reset()
            board.what = w
            Task { await board.look() }
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(title).font(.app(.heading, .semibold)).foregroundStyle(on ? .ink : .muted).lineLimit(1).fixedSize()
                if on, let n = board.list.value?.total { Text("\(n)").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2).fixedSize() }
            }
            .frame(minHeight: Metrics.touch).contentShape(.rect)
        }
        .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
    }

    private var nobody: some View {
        EmptyNote(.search, "ยังไม่มีครีเอเตอร์ตรงเงื่อนไขนี้", "ลองลดตัวกรอง หรือลงประกาศให้ครีเอเตอร์มายื่นข้อเสนอเอง", button: board.filter.count(board.what) > 0 ? "ล้างตัวกรอง" : "ลงประกาศงาน") {
            if board.filter.count(board.what) > 0 { board.filter.clear() } else { Router.shared.needAccount { Router.shared.go(.jobNew) } }
        }
    }

    private var findWithAI: some View {
        Card(padding: 14) { Row(.target, "ให้ AI ช่วยหาคนที่เหมาะ", sub: "เล่าว่าขายอะไร แล้วเลือกจากคนที่ตรงกับงาน", action: { Router.shared.needAccount { Router.shared.go(.employerFind) } }).padding(.vertical, -6) }
    }
}

private struct HireFilterPanel: View {
    @Bindable var board: HireBoard
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Panel("ตัวกรอง") {
            group("เรียงตาม", HireFilter.sorts(board.what), $board.filter.sort)
            group("ช่องทาง", [("", "ทุกช่องทาง")] + Labels.platforms.items.map { ($0.id, $0.label) }, $board.filter.platform)
            group("ผู้ติดตาม", HireFilter.followers(board.what), $board.filter.minFollowers)
            group(board.what == .services ? "งบต่อชิ้นงาน" : "ราคาเริ่มต้น", HireFilter.prices(board.what), $board.filter.maxPrice)
            if board.what == .people {
                group("สไตล์คลิป", [("", "ทุกสไตล์")] + Labels.contentStyles.items.map { ($0.id, $0.label) }, $board.filter.style)
                group("รับงานแบบ", [("", "ทุกแบบ")] + Labels.dealTypes.items.map { ($0.id, $0.label) }, $board.filter.deal)
                SwitchRow("เฉพาะคนที่รับงานอยู่", on: $board.filter.open)
            }
            SwitchRow("ยืนยันตัวตนแล้วเท่านั้น", on: $board.filter.verified)
            Button(board.list.value.map { "ดู \($0.total) \(board.what == .services ? "บริการ" : "คน")" } ?? "ดูรายการ") { dismiss() }.buttonStyle(.inkLarge)
            if board.filter.count(board.what) > 0 { Button("ล้างตัวกรอง") { withAnimation(.move) { board.filter.clear() } }.buttonStyle(.lineLarge) }
        }
    }

    private func group<T: Hashable>(_ title: String, _ options: [(T, String)], _ value: Binding<T>) -> some View {
        Field(title) { ChipWrap { ForEach(options, id: \.0) { o in Chip(o.1, on: value.wrappedValue == o.0) { value.wrappedValue = o.0 } } } }
    }
}

/// how the money moves when someone is hired here
struct SafePayNote: View {
    @State private var fees = Fees.shared
    var body: some View {
        Card(.sky) {
            HStack(spacing: 8) { Duo(.shield, 22); Text("Safe Pay").font(.app(.heading, .semibold)) }.foregroundStyle(.ink)
            VStack(alignment: .leading, spacing: 8) {
                let f = fees.now
                let lines = ["นายจ้างจ่ายราคาแพ็กเกจบวกค่าบริการ \(pct(f.buyerPct))", "เงินพักไว้กับ Edity ระหว่างทำงาน", "ไม่ตอบร่างภายใน \(Int(f.autoApproveHours)) ชม. ระบบอนุมัติให้", "ครีเอเตอร์ได้เงินหลังโพสต์จริง หักค่าบริการ \(pct(f.creatorPct))"]
                ForEach(lines.indices, id: \.self) { i in NumberedLine(number: i + 1, text: lines[i]) }
            }
        }
    }
}

struct NumberedLine: View {
    let number: Int
    let text: String
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("\(number)").font(.app(.small, .semibold)).monospacedDigit().frame(width: 12)
            Text(text).font(.app(.small)).frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(.ink).accessibilityElement(children: .combine)
    }
}
