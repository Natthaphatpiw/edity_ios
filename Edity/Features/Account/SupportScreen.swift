import SwiftUI

/// Where to ask. The address of the team comes from the server; without one there is only what the app itself can answer.
struct SupportScreen: View {
    @State private var config = AppConfig.shared
    private var contact: URL? { config.values.supportUrl.flatMap { $0.isEmpty ? nil : URL(string: $0) } }

    var body: some View {
        Screen("ช่วยเหลือและติดต่อ") {
            if let contact {
                Card {
                    CardHead("ติดต่อทีม Edity", sub: "ถามเรื่องบัญชี เครดิต หรือการชำระเงินได้")
                    Link(destination: contact) { Text("ติดต่อทีม Edity") }.buttonStyle(.inkLarge)
                }
            }
            Card(padding: 0) {
                VStack(spacing: 0) {
                    Row(.receipt, "มีปัญหากับออเดอร์", sub: "เปิดออเดอร์นั้นแล้วกดแจ้งปัญหา เงินจะพักไว้จนกว่าทีมงานจะดูแล้วตัดสิน", action: { Router.shared.go(to: .chats) })
                    Hairline()
                    Row(.receipt, "ข้อตกลงการใช้งาน", action: { Router.shared.go(.terms) })
                    Hairline()
                    Row(.card, "นโยบายความเป็นส่วนตัว", action: { Router.shared.go(.privacy) })
                }
                .padding(.horizontal, Metrics.cardPadding).padding(.vertical, 4)
            }
            Text("Edity รุ่น \(API.version)").font(.app(.small)).foregroundStyle(.ink2).frame(maxWidth: .infinity)
        }
    }
}
