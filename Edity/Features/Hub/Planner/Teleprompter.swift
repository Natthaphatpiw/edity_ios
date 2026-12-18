import SwiftUI

/// The script in large letters over the whole screen, moving by itself while the creator films.
struct Teleprompter: View {
    let text: String
    @AppStorage("prompterSpeed") private var speed = 5
    @AppStorage("prompterSize") private var size = 36
    @AppStorage("prompterMirror") private var mirror = false
    @State private var running = false
    @State private var count = 0
    /// how far the text has moved, and when the present run began
    @State private var base: CGFloat = 0
    @State private var began = Date.now
    @State private var held: CGFloat?
    @State private var height: CGFloat = 0
    @Environment(\.dismiss) private var dismiss

    private var moving: Bool { running && count == 0 && held == nil }
    /// points a second: letters a second, near how fast a Thai review is spoken
    private var rate: CGFloat { CGFloat(speed * size) * 0.16 }

    var body: some View {
        GeometryReader { box in
            TimelineView(.animation(paused: !moving)) { t in
                VStack(spacing: CGFloat(size) * 0.9) {
                    ForEach(Array(text.components(separatedBy: "\n\n").enumerated()), id: \.offset) { _, p in
                        Text(p).font(.fixed(CGFloat(size), .semibold)).lineSpacing(CGFloat(size) * 0.18).foregroundStyle(.white).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 24).frame(maxWidth: 860).frame(maxWidth: .infinity)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
                .offset(y: box.size.height * 0.28 - place(t.date))
                .frame(width: box.size.width, height: box.size.height, alignment: .top)
                .onChange(of: moving && place(t.date) >= height) { _, over in if over { stop() } }
            }
            .scaleEffect(x: mirror ? -1 : 1)
            .contentShape(.rect)
            .onTapGesture(perform: toggle)
            .gesture(drag)
        }
        .clipped()
        .overlay { if count > 0 { Text("\(count)").font(.fixed(112, .semibold)).monospacedDigit().foregroundStyle(.white).contentTransition(.numericText(countsDown: true)).frame(maxWidth: .infinity, maxHeight: .infinity).background(.black.opacity(0.55)).allowsHitTesting(false) } }
        .safeAreaInset(edge: .bottom, spacing: 0) { controls }
        .overlay(alignment: .topTrailing) { round("xmark", "ปิด") { dismiss() }.padding(.trailing, Metrics.gutter).padding(.top, 8) }
        .background(Color.ink.ignoresSafeArea())
        .statusBarHidden()
        .accessibilityAction(.magicTap, toggle)
        // the phone must not go dark in the middle of a take
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .task(id: count) {
            guard count > 0 else { return }
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            began = .now
            withAnimation { count -= 1 }
        }
    }

    private var controls: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                round("arrow.counterclockwise", "ต้นบท") { running = false; count = 0; withAnimation(.move) { base = 0 } }
                Button(action: toggle) { Label(running ? "หยุด" : "เริ่ม", systemImage: running ? "pause.fill" : "play.fill").font(.app(.lead, .semibold)).foregroundStyle(.ink).frame(maxWidth: .infinity, minHeight: 56).background(.white, in: .capsule) }.buttonStyle(Press())
                Button { Haptic.pick(); mirror.toggle() } label: { Image(systemName: "arrow.left.and.right.righttriangle.left.righttriangle.right").font(.system(size: 17, weight: .semibold)).foregroundStyle(mirror ? .ink : .white).frame(width: 48, height: 48).background(mirror ? .white : .white.opacity(0.14), in: .circle) }
                    .buttonStyle(Press()).accessibilityLabel("กลับด้านสำหรับกระจก").accessibilityAddTraits(mirror ? .isSelected : [])
            }
            HStack(spacing: 10) {
                PrompterStep(title: "ความเร็ว", value: speed, less: { pace(speed - 1) }, more: { pace(speed + 1) })
                PrompterStep(title: "ตัวหนังสือ", value: size, less: { grow(size - 4) }, more: { grow(size + 4) })
            }
        }
        .frame(maxWidth: Metrics.column).padding(.horizontal, Metrics.gutter).padding(.vertical, 12).frame(maxWidth: .infinity).background(Color.ink)
    }

    private func round(_ symbol: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: symbol).font(.system(size: 17, weight: .semibold)).foregroundStyle(.white).frame(width: 48, height: 48).background(Color.n700, in: .circle) }.buttonStyle(Press()).accessibilityLabel(label)
    }

    // MARK: moving

    private func place(_ now: Date) -> CGFloat { min(max(0, (held ?? base) + (moving ? CGFloat(max(0, now.timeIntervalSince(began))) * rate : 0)), height) }
    /// the present place becomes the start of what follows
    private func settle() { base = place(.now); began = .now }
    private func stop() { settle(); running = false }
    private func pace(_ v: Int) { Haptic.pick(); settle(); speed = min(14, max(1, v)) }
    private func grow(_ v: Int) { Haptic.pick(); let part = height > 0 ? place(.now) / height : 0, was = size; size = min(80, max(20, v)); if was != size { base = part * height * CGFloat(size * size) / CGFloat(was * was); began = .now } }
    private func toggle() {
        Haptic.tap()
        settle()
        if !running, base >= height { base = 0 }
        withAnimation { count = running ? 0 : 3 }
        running.toggle()
    }
    private var drag: some Gesture {
        DragGesture(minimumDistance: 8).onChanged { g in if held == nil { settle() }; held = min(max(0, base - g.translation.height), height) }.onEnded { _ in base = held ?? base; held = nil; began = .now }
    }
}

private struct PrompterStep: View {
    let title: String
    let value: Int
    let less: () -> Void
    let more: () -> Void
    var body: some View {
        HStack(spacing: 0) {
            Button(action: less) { Image(systemName: "minus").frame(width: 44, height: 48).contentShape(.rect) }.buttonStyle(Press()).accessibilityLabel("ลด\(title)")
            VStack(spacing: 0) { Text(title).font(.app(.tiny)).foregroundStyle(.n300); Text("\(value)").font(.app(.body, .semibold)).monospacedDigit() }.frame(maxWidth: .infinity).accessibilityElement(children: .combine)
            Button(action: more) { Image(systemName: "plus").frame(width: 44, height: 48).contentShape(.rect) }.buttonStyle(Press()).accessibilityLabel("เพิ่ม\(title)")
        }
        .font(.system(size: 16, weight: .semibold)).foregroundStyle(.white).padding(.horizontal, 4).frame(minHeight: 52).background(.white.opacity(0.12), in: .capsule)
    }
}
