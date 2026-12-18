import SwiftUI

/// Two ways to the same people: describe the work and let Edity propose, or look through the list with filters.
struct EmployerFindScreen: View {
    private enum Way: Hashable { case brief, list }
    @State private var way = Way.brief
    @State private var page = Pages<Paged<CreatorCard>>("/v1/market/creators")

    var body: some View {
        EmployerGate {
            // on the side of the AI there is nothing to read again
            Screen("หาครีเอเตอร์", wide: true, refresh: { if way == .list { await page.load() } }) {
                Segmented([(Way.brief, "ให้ AI ช่วยหา"), (.list, "เลือกดูเอง")], value: $way).reading()
                if way == .brief { BriefSide().reading() } else { CreatorBrowse(page: page) }
            } trailing: { RoundButton("star", "ครีเอเตอร์ที่เก็บไว้") { Router.shared.go(.employerSaved) } }
        }
    }
}

private struct BriefSide: View {
    @State private var store = MatchStore.shared
    var body: some View {
        Card {
            CardHead("ให้ AI ช่วยหา", sub: "ได้รายชื่อไม่เกิน 5 คน เรียงตามความเข้ากับงาน พร้อมเหตุผลและสิ่งที่ควรเช็กก่อนจ้าง")
            BriefBox(remembers: true)
        }
        if let k = store.last, !k.answer.results.isEmpty { LastMatchRow(kept: k) }
    }
}

/// the way back to the last answer
struct LastMatchRow: View {
    let kept: MatchStore.Kept
    var body: some View {
        Card(padding: 0) {
            Row("ครีเอเตอร์ที่เข้ากับบรีฟนี้ \(kept.answer.results.count) คน", sub: kept.request.brief, action: { Router.shared.go(.employerMatch) }, trailing: {
                HStack(spacing: -14) { ForEach(kept.answer.results.prefix(3), id: \.creator.id) { Avatar($0.creator.name, image: $0.creator.avatar, size: 36).overlay(Circle().strokeBorder(.white, lineWidth: 2)) } }
            })
            .lineLimit(2).padding(.horizontal, Metrics.cardPadding).padding(.vertical, 4)
        }
    }
}

private struct CreatorBrowse: View {
    @State private var words = ""
    @State private var filter = CreatorFilter()
    @State private var sort = "recommended"
    let page: Pages<Paged<CreatorCard>>
    @State private var filtering = false
    @State private var reading = false

    private struct Ask: Equatable { var words: String; var filter: CreatorFilter; var sort: String }
    private var ask: Ask { Ask(words: words.trimmingCharacters(in: .whitespaces), filter: filter, sort: sort) }

    var body: some View {
        HStack(spacing: 10) {
            SearchField(text: $words, prompt: "ชื่อ แนะนำตัว หรือจังหวัด")
            Button { filtering = true } label: {
                Duo(.filter, 22).frame(width: 52, height: 52).background(.white, in: .circle).lift()
                    .overlay(alignment: .topTrailing) { if !filter.active.isEmpty { Text("\(filter.active.count)").font(.app(.tiny, .semibold)).foregroundStyle(.white).frame(minWidth: 20, minHeight: 20).background(.ink, in: .circle).offset(x: 2, y: -2) } }
            }
            .buttonStyle(Press()).accessibilityLabel("ตัวกรอง").accessibilityValue(filter.active.isEmpty ? "" : "ใช้อยู่ \(filter.active.count) ข้อ")
        }
        .reading()
        if !filter.active.isEmpty {
            ChipRow {
                ForEach(filter.active) { a in
                    Button { Haptic.pick(); a.clear(&filter) } label: {
                        HStack(spacing: 8) { Text(a.label).font(.app(.small)).lineLimit(1).minimumScaleFactor(0.97); Image(systemName: "xmark").font(.system(size: 11, weight: .semibold)).foregroundStyle(.ink2) }
                            .foregroundStyle(.ink).padding(.horizontal, 16).frame(minHeight: Metrics.touch).background(.white, in: .capsule).lift()
                    }
                    .buttonStyle(Press()).accessibilityLabel("เอาตัวกรอง \(a.label) ออก")
                }
                if filter.active.count > 1 { TextLink("ล้างตัวกรอง") { filter = CreatorFilter() }.padding(.vertical, 10).padding(.horizontal, 6) }
            }
        }
        Group {
            if let v = page.value { list(v.items) }
            else if case .failed(let t) = page.phase { Card { Trouble(text: t) { Task { await page.load() } } }.reading() }
            else { Card { RowSkeleton(rows: 5) }.reading().accessibilityElement(children: .ignore).accessibilityLabel("กำลังโหลด") }
        }
        .task(id: ask) {
            let a = ask
            if page.value != nil { try? await Task.sleep(for: .milliseconds(280)); guard !Task.isCancelled else { return } }
            page.ask(a.filter.query(a.words, a.sort))
            reading = true
            await page.load()
            if !Task.isCancelled { reading = false }
        }
        .sheet(isPresented: $filtering) { CreatorFilterSheet(filter: $filter, found: reading || page.value == nil ? nil : page.total) }
    }

    @ViewBuilder private func list(_ items: [CreatorCard]) -> some View {
        if items.isEmpty {
            Card {
                if filter.active.isEmpty, ask.words.isEmpty {
                    EmptyNote(.users, "ยังไม่มีครีเอเตอร์ที่เปิดโปรไฟล์", "ครีเอเตอร์กำลังทยอยเปิดโปรไฟล์ ระหว่างนี้ลงประกาศงานไว้ได้ คนที่สนใจจะยื่นข้อเสนอเข้ามาเอง", button: "ลงประกาศงาน") { Router.shared.go(.jobNew) }
                } else {
                    EmptyNote(.search, "ไม่มีครีเอเตอร์ที่ตรงกับตัวกรองนี้", "ลองเอาตัวกรองออกบางข้อ หรือเล่างานให้ AI ช่วยหา", button: "ล้างตัวกรอง") { filter = CreatorFilter(); words = "" }
                }
            }
            .reading()
        } else {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("พบ \(Fmt.number(Double(page.total))) คน").font(.app(.lead, .semibold)).foregroundStyle(.ink)
                    Spacer()
                    Menu { Picker("เรียงลำดับ", selection: $sort) { ForEach(CreatorFilter.sorts, id: \.0) { Text($0.1).tag($0.0) } } } label: {
                        HStack(spacing: 6) { Text(CreatorFilter.sorts.first { $0.0 == sort }?.1 ?? "").font(.app(.small, .medium)); Image(systemName: "chevron.up.chevron.down").font(.system(size: 11, weight: .semibold)) }.foregroundStyle(.skyDeep).frame(minHeight: 44).contentShape(.rect)
                    }
                    .accessibilityLabel("เรียงลำดับ")
                }
                Text("ผู้ติดตามและยอดดูเป็นตัวเลขที่ครีเอเตอร์กรอกเอง" + (filter.price.isEmpty ? "" : " ตัวกรองราคาไม่รวมคนที่ยังไม่ระบุราคา")).font(.app(.small)).foregroundStyle(.ink2)
            }
            .padding(.horizontal, 4)
            CreatorListCard(creators: items).opacity(reading ? 0.6 : 1)
            MoreRows(page)
        }
    }
}
