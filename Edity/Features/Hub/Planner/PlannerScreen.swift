import SwiftUI

/// The clips to make, the jobs taken and the money due: one list, looked at four ways.
struct PlannerScreen: View {
    private enum Way: String, Hashable { case calendar, board, deals, table }
    private enum Sheet: Identifiable {
        case add, new(PlannerKind, String?, String), edit(String), drill(PlannerDrill), script
        var id: String { switch self { case .add: "add"; case .new(let k, _, _): "new-\(k)"; case .edit(let i): i; case .drill(let d): d.id; case .script: "script" } }
    }

    @State private var store = PlannerStore.shared
    @AppStorage("plannerWay") private var way = Way.calendar
    @State private var month = Day.month(Day.today)
    @State private var day = Day.today
    @State private var sheet: Sheet?
    @State private var share: ShareThing?
    @State private var seeding = false
    /// the idea the open script was kept as, so keeping it again changes that one
    @State private var idea: String?

    var body: some View {
        Screen("แพลนเนอร์", refresh: { await store.load() }) {
            Load(store.loader) { content($0) } skeleton: { VStack(spacing: Metrics.gap) { Bone(height: 56, radius: 28); Bone(height: 340, radius: 24); Bone(height: 180, radius: 24) } }
        } trailing: {
            Menu {
                Button("เขียนสคริปต์ก่อนถ่าย", systemImage: "text.alignleft") { idea = nil; sheet = .script }
                if !store.items.isEmpty || !store.orders.isEmpty { Button("ดาวน์โหลด CSV \(Fmt.thai(month + "-01").split(separator: " ").dropFirst().joined(separator: " "))", systemImage: "square.and.arrow.down", action: export) }
            } label: { RoundFace(symbol: "ellipsis") }
                .disabled(store.loader.value == nil).accessibilityLabel("เพิ่มเติม")
        } bottom: {
            Button("เพิ่มไอเดียหรืองาน") { sheet = .add }.buttonStyle(.inkLarge).disabled(store.loader.value == nil)
        }
        .onAppear { store.claim() }
        .environment(\.openEntry) { open($0) }
        .sheet(item: $sheet) { show($0) }
        .shares($share)
        .onChange(of: month) { _, m in if Day.month(day) != m { day = m == Day.month(Day.today) ? Day.today : m + "-01" } }
        .onChange(of: day) { _, d in if Day.month(d) != month { withAnimation(.move) { month = Day.month(d) } } }
    }

    @ViewBuilder private func content(_ d: PlannerData) -> some View {
        if d.items.isEmpty { blank }
        if !d.items.isEmpty || !d.orders.isEmpty {
            Segmented([(Way.calendar, "ปฏิทิน"), (.board, "บอร์ด"), (.deals, "ดีล"), (.table, "รายการ")], value: $way)
            MonthBar(month: $month).padding(.top, 4)
            view(d)
            MonthMoney(month: month, sums: PlannerSums(d, month: month)) { sheet = .drill($0) }
            samplesNote(d)
            PlannerUpcoming(items: d.items, orders: d.orders)
        }
    }

    @ViewBuilder private func view(_ d: PlannerData) -> some View {
        switch way {
        case .calendar:
            let entries = Dictionary(grouping: (d.items.map { PlannerEntry($0) } + d.orders.map { PlannerEntry($0) }).sorted(by: PlannerEntry.order).filter { $0.date != nil }) { $0.date! }
            MonthGrid(month: $month, day: $day, entries: entries)
            MonthKey()
            DayCard(day: day, entries: entries[day] ?? []) { sheet = .new(.content, day, "") }
            NoDayCard(items: d.items.filter { $0.day == nil }.sorted { $0.createdAt < $1.createdAt })
        case .board:
            scope("งานของ\(Day.monthName(month)) และที่ยังไม่ลงวัน")
            PlannerLanes(lanes: PlannerLane.board(d.items, month: month), empty: { "ยังไม่มีใน “\($0.title)”" }) { id, step in
                if let i = store.item(id), i.kind != .income, i.status.rawValue != step { store.change(id, ["status": .string(step)]) }
            }
        case .deals:
            scope("งานจ้างทุกเดือนที่ยังไม่จบ และที่จบใน\(Day.monthName(month))")
            PlannerLanes(lanes: PlannerLane.deals(d.items, d.orders, month: month), empty: { _ in "ยังไม่มี" }, deals: true) { id, step in
                if let i = store.item(id), i.kind == .job, i.stage.rawValue != step { store.change(id, ["crmStage": .string(step)]) }
            }
        case .table:
            PlannerList(items: d.items, orders: d.orders, month: month)
        }
    }

    private func scope(_ text: String) -> some View { Text(text).font(.app(.small)).foregroundStyle(.n700).padding(.horizontal, 6) }

    // MARK: an empty planner

    private static let sample = "ตัวอย่าง:"

    private var blank: some View {
        Card {
            CardHead("แพลนเนอร์ยังว่างอยู่")
            Text("ที่นี่เก็บคลิปที่คุณจะทำพร้อมขั้นตอนของแต่ละคลิป งานจ้างพร้อมวันส่ง และเงินที่ได้รับแล้วหรือยังรออยู่").font(.app(.body)).foregroundStyle(.ink2)
            Text("กดปุ่มด้านล่างเพื่อจดไอเดียแรก หรือใส่ตัวอย่าง 3 รายการดูก่อนก็ได้ ลบออกได้ทุกเมื่อ").font(.app(.body)).foregroundStyle(.ink2)
            Button(seeding ? "กำลังใส่ตัวอย่าง" : "ลองใส่ตัวอย่างให้ดู") { seed() }.buttonStyle(.line).disabled(seeding)
        }
    }

    @ViewBuilder private func samplesNote(_ d: PlannerData) -> some View {
        let rows = d.items.filter { $0.title.hasPrefix(Self.sample) && !$0.isTemp }
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                Text("มีรายการตัวอย่าง \(rows.count) รายการ และตัวเลขด้านบนนับรวมอยู่ด้วย").font(.app(.small)).foregroundStyle(.ink2)
                Button("ลบตัวอย่างออก") { Task { for r in rows { await store.remove(r.id) } } }.font(.app(.small, .medium)).foregroundStyle(.skyDeep).frame(minHeight: Metrics.touch).buttonStyle(.plain)
            }
            .padding(.horizontal, 6)
        }
    }

    /// three rows that show what each kind looks like; they are deleted when done looking
    private func seed() {
        seeding = true
        let today = Day.today, steps = PlannerDraft.templates[0].steps.enumerated().map { JSONValue.object(["id": .string("c_s\($0.offset)"), "text": .string($0.element), "done": .bool($0.offset < 3)]) }
        let rows: [PlannerStore.Patch] = [
            ["kind": "content", "title": .string("\(Self.sample) 5 ของใช้ที่ซื้อซ้ำ"), "status": "script", "date": .string(Day.add(today, 2)), "platforms": ["tiktok"], "notes": "เปิดด้วยของที่ใช้หมดไวที่สุด"],
            ["kind": "job", "title": .string("\(Self.sample) รีวิวเซรั่มให้แบรนด์"), "status": "shoot", "date": .string(Day.add(today, 5)), "time": "18:00", "platforms": ["tiktok", "instagram"], "brand": "แบรนด์ตัวอย่าง", "dealType": "paid", "amount": 3500, "pay": "waiting", "checklist": .list(steps)],
            ["kind": "income", "title": .string("\(Self.sample) ค่าคอมมิชชันปักตะกร้า"), "date": .string(today), "brand": "ร้านตัวอย่าง", "dealType": "affiliate", "amount": 1200, "pay": "paid"],
        ]
        Task { for r in rows { await store.create(r) }; seeding = false }
    }

    // MARK: sheets

    private func open(_ e: PlannerEntry) { if let i = e.item { sheet = .edit(i.id) } else if let o = e.order { Router.shared.go(.order(o.id)) } }

    /// closes every sheet, then goes on
    private func leave(_ after: @escaping @MainActor () -> Void) { sheet = nil; Task { try? await Task.sleep(for: .milliseconds(450)); after() } }

    @ViewBuilder private func show(_ s: Sheet) -> some View {
        switch s {
        case .add: PlannerAddPanel { sheet = .new($0, nil, $1) }
        case .new(let kind, let date, let title): PlannerNewSheet(kind: kind, date: date, title: title)
        case .edit(let id): PlannerEditorSheet(id: id, leave: leave)
        case .drill(let d): DrillSheet(drill: d, month: month, leave: leave)
        case .script: ScriptStudio(saveLabel: "เก็บเป็นไอเดียในแพลนเนอร์", leave: leave, keep: keepIdea)
        }
    }

    private func keepIdea(_ s: ScriptData) async throws {
        if let idea, store.item(idea) != nil {
            if case .failed(let e) = await store.patch(idea, ["scriptData": JSONValue(encoding: s) ?? .null], quiet: true) { throw e }
            return
        }
        let body: PlannerStore.Patch = ["kind": "content", "title": .string(String(s.product.prefix(120))), "status": "script", "platforms": ["tiktok"], "scriptData": JSONValue(encoding: s) ?? .null]
        switch await store.create(body, quiet: true) { case .ok(let i): idea = i.id; case .failed(let e): throw e }
    }

    private func export() {
        guard let d = store.loader.value else { return }
        do {
            guard let f = try PlannerCSV.file(d, month: month) else { Toast.show("\(Day.monthName(month))ยังไม่มีรายการที่ลงวันไว้ จึงไม่มีอะไรให้ดาวน์โหลด", .plain); return }
            share = ShareThing(f)
        } catch { Toast.show("ทำไฟล์ไม่สำเร็จ ลองใหม่อีกครั้ง", .bad) }
    }
}
