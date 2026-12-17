import SwiftUI

/// The first thing after installing: who Edity is, and two ways in.
struct WelcomeScreen: View {
    let done: () -> Void
    @State private var ai = AI.shared
    @State private var bob = false
    @State private var sheetHeight = 0.0
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        GeometryReader { g in
            // the words and the two ways in come first; น้อง Edity gets the height they leave, and steps aside when that is too little
            let left = g.size.height - sheetHeight, wordmark = left > 150
            ZStack(alignment: .bottom) {
                LinearGradient(colors: [.sky, .sky2, Color(hex: 0xe9f2fd)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
                Hills().ignoresSafeArea()
                VStack(spacing: 0) {
                    if wordmark { Image(.wordmark).resizable().scaledToFit().frame(height: left > 240 ? 34 : 28).padding(.top, left > 240 ? 24 : 12).accessibilityLabel("Edity") }
                    Spacer(minLength: 10)
                    // her feet stand behind the sheet
                    if left > 90 { Image(.star).resizable().scaledToFit().frame(maxWidth: 310).offset(y: bob ? -5 : 5).padding(.bottom, -34).accessibilityHidden(true) }
                    // rises to just under the clock and scrolls from there: with the largest letters it is taller than the phone
                    ScrollView { words.onGeometryChange(for: Double.self) { $0.size.height } action: { sheetHeight = $0 } }
                        .scrollBounceBehavior(.basedOnSize).scrollIndicators(.hidden)
                        .frame(height: min(max(sheetHeight, 1), g.size.height - 12))
                        .background { UnevenRoundedRectangle(topLeadingRadius: 40, topTrailingRadius: 40, style: .continuous).fill(.white).ignoresSafeArea(edges: [.bottom, .horizontal]) }
                }
            }
        }
        .task { await ai.load() }
        .onAppear { if !still { withAnimation(.easeInOut(duration: 2.2).repeatForever()) { bob = true } } }
    }

    private var words: some View {
        VStack(spacing: 12) {
            Text("มีคลิปที่ชอบ\nให้ Edity ตัดตามได้เลย").font(.app(.hero, .semibold)).foregroundStyle(.ink).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
            Text("ได้คลิปพร้อมโพสต์ แล้วแก้ต่อได้ทุกชิ้น").font(.app(.body)).foregroundStyle(.ink2).fixedSize(horizontal: false, vertical: true).padding(.bottom, 12)
            Button("เข้าสู่ระบบหรือสมัคร") { done(); Task { try? await Task.sleep(for: .milliseconds(320)); Router.shared.signIn() } }.buttonStyle(.inkLarge)
            Button("ลองดูก่อน", action: done).buttonStyle(.lineLarge)
            Text(ai.bonus.map { "สมัครใหม่ได้ \($0) เครดิตฟรี" } ?? "เริ่มใช้ได้ฟรี").font(.app(.small)).foregroundStyle(.ink2).padding(.top, 6)
        }
        .multilineTextAlignment(.center)
        .environment(\.inCard, true)
        .frame(maxWidth: 480).padding(.horizontal, 24).padding(.top, 32).padding(.bottom, 12).frame(maxWidth: .infinity)
    }
}

/// two pale discs behind the mascot
private struct Hills: View {
    var body: some View {
        GeometryReader { g in
            Circle().fill(.white.opacity(0.16)).frame(width: 260).position(x: g.size.width * 0.96, y: g.size.height * 0.26)
            Circle().fill(.white.opacity(0.2)).frame(width: 230).position(x: g.size.width * 0.1, y: g.size.height * 0.44)
        }
        .accessibilityHidden(true)
    }
}

/// An app too old for the server: the only way on is the store.
struct UpdateScreen: View {
    @State private var config = AppConfig.shared
    var body: some View {
        VStack(spacing: 14) {
            Image(.star).resizable().scaledToFit().frame(width: 190)
            Text("อัปเดตแอปก่อนใช้ต่อ").font(.app(.title, .semibold)).foregroundStyle(.ink)
            Text(config.notice ?? "แอปรุ่นนี้ใช้กับระบบปัจจุบันไม่ได้แล้ว โปรเจกต์ในเครื่องยังอยู่ครบหลังอัปเดต").font(.app(.body)).foregroundStyle(.ink2)
            if let u = config.values.storeUrl.flatMap(URL.init) { Link(destination: u) { Text("เปิดหน้าอัปเดต") }.buttonStyle(.inkLarge).padding(.top, 10) }
        }
        .multilineTextAlignment(.center).padding(28).frame(maxWidth: 480).frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { SkyTop(tall: true) }
    }
}
