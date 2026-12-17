import SwiftUI

/// Under the picture: play, the time, the shape of the frame, safe zones, the whole screen.
struct PlayerBar: View {
    let model: EditorModel
    @Binding var full: Bool
    @Environment(\.horizontalSizeClass) private var wide

    var body: some View {
        // what matters least steps aside first: the frame steps (the ruler has them too), then the safe zones
        ViewThatFits(in: .horizontal) {
            if wide == .regular { row(steps: true, safe: true) }
            row(steps: false, safe: true)
            row(steps: false, safe: false)
        }
        .foregroundStyle(full ? .white : .ink)
        .padding(.horizontal, 12)
        .frame(height: 56)
    }

    private func row(steps: Bool, safe: Bool) -> some View {
        HStack(spacing: 8) {
            PlayButton(model: model)
            PlayerClock(model: model)
            Spacer(minLength: 4)
            if steps {
                bare("backward.frame", "ถอยหนึ่งเฟรม") { model.step(-1) }
                bare("forward.frame", "ไปข้างหน้าหนึ่งเฟรม") { model.step(1) }
            }
            if !full {
                shape
                if safe, model.project.aspectRatio == .n916 { SafePicker(model: model) }
            }
            bare(full ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right", full ? "ออกจากเต็มจอ" : "ดูเต็มจอ") { withAnimation(.move) { full.toggle() } }
        }
    }

    private var shape: some View {
        Menu {
            Picker("สัดส่วนภาพ", selection: Binding { model.project.aspectRatio } set: { v in model.commit { var p = $0; p.aspectRatio = v; return p } }) {
                ForEach(AspectRatio.shapes, id: \.0) { Text($0.1).tag($0.0) }
            }
        } label: {
            Text(model.project.aspectRatio.rawValue).font(.app(.label, .medium)).monospacedDigit().foregroundStyle(.ink).lineLimit(1).fixedSize().padding(.horizontal, 14).frame(height: 40).background(.white, in: .capsule).lift().frame(minHeight: Metrics.touch)
        }
        .accessibilityLabel("สัดส่วนภาพ").accessibilityValue(model.project.aspectRatio.rawValue)
    }

    private func bare(_ symbol: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol).font(.fixed(16, .medium)).frame(width: Metrics.touch, height: Metrics.touch).contentShape(.rect) }.buttonStyle(Press()).accessibilityLabel(label)
    }
}

struct PlayButton: View {
    let model: EditorModel
    var body: some View {
        Button { model.toggle() } label: {
            Image(systemName: model.playing ? "pause.fill" : "play.fill").font(.fixed(17)).foregroundStyle(.ink).offset(x: model.playing ? 0 : 1).frame(width: 46, height: 46).background(.white, in: .circle).lift()
        }
        .buttonStyle(Press()).accessibilityLabel(model.playing ? "หยุด" : "เล่น")
    }
}

/// The moment under the playhead, with as many digits as the ruler. A tap lets one type an exact moment.
private struct PlayerClock: View {
    let model: EditorModel
    @State private var asking = false
    @State private var typed = ""

    var body: some View {
        let digits = TimeScale.tick(model.pps).decimals, now = TimeScale.clock(model.time, digits)
        Button {
            model.pause()
            typed = TimeScale.clock(model.time, max(2, digits))
            asking = true
        } label: {
            ViewThatFits(in: .horizontal) {
                (Text(now).fontWeight(.medium) + Text(" / " + TimeScale.clock(model.length)).foregroundStyle(.muted))
                Text(now).fontWeight(.medium)
            }
            .font(.app(.label)).monospacedDigit().lineLimit(1).frame(minHeight: Metrics.touch).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("เวลาปัจจุบัน \(now) จาก \(TimeScale.clock(model.length)) กดเพื่อพิมพ์เวลาที่จะไป")
        .alert("ไปที่เวลา", isPresented: $asking) {
            TextField("00:04.25", text: $typed).keyboardType(.numbersAndPunctuation)
            Button("ไป") { if let t = TimeScale.parse(typed) { model.seek(t) } else { model.say("พิมพ์เวลาแบบ 4.25 หรือ 1:02.5", .bad) } }
            Button("ยกเลิก", role: .cancel) {}
        } message: { Text("พิมพ์ได้ละเอียดถึง 0.000001 วินาที เช่น 4.25 หรือ 1:02.5") }
    }
}

private struct SafePicker: View {
    let model: EditorModel
    var body: some View {
        Menu {
            Picker("ดูเซฟโซนของ", selection: Binding { model.safeView } set: { model.safeView = $0 }) {
                ForEach(SafeView.allCases) { Text($0.label).tag(Optional($0)) }
                Text("ไม่แสดง").tag(SafeView?.none)
            }
        } label: {
            Text("เซฟโซน").font(.app(.label, model.safeView == nil ? .regular : .semibold)).foregroundStyle(model.safeView == nil ? .ink2 : .ink).lineLimit(1).padding(.horizontal, 4).frame(minHeight: Metrics.touch).contentShape(.rect)
        }
        .accessibilityLabel("แสดงเซฟโซน").accessibilityValue(model.safeView?.label ?? "ไม่แสดง")
    }
}

/// A line to slide through the whole clip while a tool covers the timeline.
struct ScrubLine: View {
    let model: EditorModel
    var body: some View {
        GeometryReader { g in
            let part = model.length > 0 ? model.time / model.length : 0
            ZStack(alignment: .leading) {
                Capsule().fill(.n300).frame(height: 4)
                Capsule().fill(.ink).frame(width: g.size.width * part, height: 4)
                Circle().fill(.ink).frame(width: 14, height: 14).offset(x: (g.size.width - 14) * part)
            }
            .frame(maxHeight: .infinity).contentShape(.rect)
            .gesture(DragGesture(minimumDistance: 0).onChanged { d in
                model.pause()
                model.seek(model.length * (d.location.x / max(1, g.size.width)).clamped(0...1))
            })
        }
        .frame(height: 28)
        .accessibilityElement().accessibilityLabel("ตำแหน่งในคลิป").accessibilityValue(TimeScale.clock(model.time, 1))
        .accessibilityAdjustableAction { model.pause(); model.seek(model.time + ($0 == .increment ? 1 : -1)) }
    }
}
