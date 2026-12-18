import SwiftUI

/// One subject of a form: a card with its heading and its fields.
struct FormCard<Content: View>: View {
    let title: String
    var sub: String?
    @ViewBuilder var content: Content
    init(_ title: String, sub: String? = nil, @ViewBuilder content: () -> Content) { self.title = title; self.sub = sub; self.content = content() }
    var body: some View { Card(spacing: 18) { CardHead(title, sub: sub); content } }
}

/// A heading that folds what is under it away: a card of its own, or the foot of one.
struct FoldHead: View {
    let title: String
    var sub: String?
    @Binding var open: Bool
    init(_ title: String, sub: String? = nil, open: Binding<Bool>) { self.title = title; self.sub = sub; _open = open }
    var body: some View {
        Button { withAnimation(.move) { open.toggle() } } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.app(.heading, .semibold)).foregroundStyle(.ink)
                    if let sub { Text(sub).font(.app(.small)).foregroundStyle(.ink2) }
                }
                .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.down").font(.system(size: 14, weight: .semibold)).foregroundStyle(.n400).rotationEffect(.degrees(open ? 180 : 0))
            }
            .frame(minHeight: Metrics.touch).contentShape(.rect)
        }
        .buttonStyle(RowPress()).accessibilityValue(open ? "เปิดอยู่" : "ปิดอยู่")
    }
}

/// Chips of a label list bound to a form's value. `max` stops further picks; `single` swaps the pick.
struct ChipPicks<T: LooseText>: View {
    let labels: [LabelMap.Item]
    @Binding var picked: [T]
    var max: Int?
    var single = false
    init(_ labels: LabelMap, picked: Binding<[T]>, max: Int? = nil, single: Bool = false) { self.labels = labels.items; _picked = picked; self.max = max; self.single = single }

    var body: some View {
        ChipWrap {
            ForEach(labels) { l in
                let key = T(rawValue: l.id), on = picked.contains(key), full = !single && !on && picked.count >= max ?? .max
                Chip(l.label, on: on) {
                    if single { picked = [key] } else if on { picked.removeAll { $0 == key } } else { picked.append(key) }
                }
                .disabled(full).opacity(full ? 0.42 : 1)
            }
        }
    }
}

/// One of a list, in a menu that looks like a field.
struct MenuInput<T: Hashable>: View {
    let title: String
    let options: [(T, String)]
    @Binding var value: T
    var help: String?
    init(_ title: String, _ options: [(T, String)], value: Binding<T>, help: String? = nil) { self.title = title; self.options = options; _value = value; self.help = help }

    var body: some View {
        Field(title, help: help) {
            Menu {
                Picker(title, selection: $value) { ForEach(options, id: \.0) { Text($0.1).tag($0.0) } }
            } label: {
                FieldFace(text: options.first { $0.0 == value }?.1 ?? "", symbol: "chevron.up.chevron.down")
            }
            .accessibilityLabel(title)
        }
    }
}

/// what a field that opens something shows: its value and a small sign at the right
struct FieldFace: View {
    let text: String
    var empty = "เลือก"
    var symbol: String
    var body: some View {
        HStack(spacing: 8) {
            Text(text.isEmpty ? empty : text).foregroundStyle(text.isEmpty ? .muted : .ink).lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: symbol).font(.system(size: 13, weight: .semibold)).foregroundStyle(.muted)
        }
        .fieldBox(face: true).contentShape(.rect)
    }
}

/// A day as the server writes it, "2026-12-15", picked from a calendar sheet; can be left empty.
struct DayInput: View {
    let title: String
    @Binding var day: String?
    var empty = "เลือกวันที่"
    var from: Date?
    var to: Date?
    var clears = true
    var help: String?
    @State private var open = false
    init(_ title: String, day: Binding<String?>, empty: String = "เลือกวันที่", from: Date? = nil, to: Date? = nil, clears: Bool = true, help: String? = nil) { self.title = title; _day = day; self.empty = empty; self.from = from; self.to = to; self.clears = clears; self.help = help }

    var body: some View {
        Field(title, help: help) {
            Button { open = true } label: { FieldFace(text: Fmt.thai(day), empty: empty, symbol: "calendar") }.buttonStyle(Press()).accessibilityLabel(title).accessibilityValue(day == nil ? "ยังไม่เลือก" : Fmt.thai(day))
        }
        .sheet(isPresented: $open) { DayPanel(title: title, day: $day, from: from, to: to, clears: clears) }
    }
}

struct DayPanel: View {
    let title: String
    @Binding var day: String?
    let from: Date?
    var to: Date?
    let clears: Bool
    @State private var date = Date.now
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Panel(title.isEmpty ? "เลือกวันที่" : title) {
            DatePicker("", selection: $date, in: (from ?? .distantPast)...(to ?? .distantFuture), displayedComponents: .date).datePickerStyle(.graphical).labelsHidden().tint(.ink).environment(\.locale, Locale(identifier: "th_TH")).environment(\.calendar, Calendar(identifier: .buddhist))
            Button("ตกลง") { day = Fmt.day(date); dismiss() }.buttonStyle(.inkLarge)
            if clears, day != nil { Button("ล้างวันที่") { day = nil; dismiss() }.buttonStyle(.lineLarge) }
        }
        .onAppear { date = Fmt.date(day) ?? max(from ?? .now, .now) }
    }
}

/// A time of day, "18:30"; can be left empty.
struct TimeInput: View {
    let title: String
    @Binding var time: String?
    @State private var open = false
    init(_ title: String, time: Binding<String?>) { self.title = title; _time = time }
    var body: some View {
        Field(title) {
            Button { open = true } label: { FieldFace(text: time ?? "", empty: "ไม่ระบุ", symbol: "clock") }.buttonStyle(Press()).accessibilityLabel(title).accessibilityValue(time ?? "ไม่ระบุ")
        }
        .sheet(isPresented: $open) { TimePanel(title: title, time: $time) }
    }
}

private struct TimePanel: View {
    let title: String
    @Binding var time: String?
    @State private var date = Date.now
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Panel(title) {
            DatePicker("", selection: $date, displayedComponents: .hourAndMinute).datePickerStyle(.wheel).labelsHidden().frame(maxWidth: .infinity).environment(\.locale, Locale(identifier: "en_GB"))
            Button("ตกลง") { let c = Fmt.calendar.dateComponents([.hour, .minute], from: date); time = String(format: "%02d:%02d", c.hour!, c.minute!); dismiss() }.buttonStyle(.inkLarge)
            if time != nil { Button("ไม่ระบุเวลา") { time = nil; dismiss() }.buttonStyle(.lineLarge) }
        }
        .onAppear {
            let p = (time ?? "18:00").split(separator: ":").compactMap { Int($0) }
            if p.count == 2 { date = Fmt.calendar.date(bySettingHour: p[0], minute: p[1], second: 0, of: .now) ?? .now }
        }
    }
}

/// A list of short lines a form grows one by one: deliverables, points of a brief.
struct LinesInput: View {
    let title: String
    @Binding var lines: [String]
    let prompt: String
    var max = 8
    var limit = 120
    var help: String?
    var add = "เพิ่มอีกข้อ"
    init(_ title: String, lines: Binding<[String]>, prompt: String, max: Int = 8, limit: Int = 120, help: String? = nil, add: String = "เพิ่มอีกข้อ") { self.title = title; _lines = lines; self.prompt = prompt; self.max = max; self.limit = limit; self.help = help; self.add = add }

    var body: some View {
        Field(title, help: help) {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(lines.indices, id: \.self) { i in
                    HStack(spacing: 4) {
                        TextInput("", text: Binding(get: { lines.indices.contains(i) ? lines[i] : "" }, set: { if lines.indices.contains(i) { lines[i] = $0 } }), prompt: prompt, limit: limit)
                        if lines.count > 1 { Button { lines.remove(at: i) } label: { Image(systemName: "xmark").font(.system(size: 14, weight: .semibold)).foregroundStyle(.ink2).frame(width: 44, height: 44).contentShape(.rect) }.buttonStyle(Press()).accessibilityLabel("เอาข้อ \(i + 1) ออก") }
                    }
                }
                if lines.count < max { Button(add, systemImage: "plus") { lines.append("") }.buttonStyle(.lineSmall) }
            }
        }
    }
}

/// Work that takes a while: what is happening, how far, and a bar.
struct ProgressLine: View {
    let title: String
    let value: Double
    init(_ title: String, _ value: Double) { self.title = title; self.value = value }
    var body: some View {
        VStack(spacing: 8) {
            HStack { Text(title).foregroundStyle(.ink); Spacer(); Text("\(Int((value * 100).rounded()))%").monospacedDigit().foregroundStyle(.ink2) }.font(.app(.small))
            Meter(value)
        }
        .accessibilityElement(children: .ignore).accessibilityLabel(title).accessibilityValue("\(Int((value * 100).rounded())) เปอร์เซ็นต์")
    }
}

/// how much of something is used
struct Meter: View {
    let value: Double
    var height: CGFloat = 10
    init(_ value: Double, height: CGFloat = 10) { self.value = value; self.height = height }
    var body: some View {
        Capsule().fill(.n200).frame(height: height)
            .overlay(alignment: .leading) { GeometryReader { g in Capsule().fill(.sky).frame(width: Swift.max(value > 0 ? height : 0, g.size.width * min(1, value))) } }
            .accessibilityHidden(true)
    }
}
