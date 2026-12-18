import SwiftUI

/// Creators the employer starred, newest first.
struct EmployerSavedScreen: View {
    @State private var list = Loader<Paged<CreatorCard>> { try await API.get("/v1/employer/saved") }

    var body: some View {
        EmployerGate {
            Screen("ครีเอเตอร์ที่เก็บไว้", wide: true, refresh: { await list.load() }) {
                Load(list) { page in
                    if page.items.isEmpty {
                        Card { EmptyNote(.star, "ยังไม่ได้เก็บครีเอเตอร์คนไหน", "กดรูปดาวท้ายแถวของครีเอเตอร์ หรือปุ่มเก็บไว้ก่อนในผลที่ AI หาให้", button: "ไปหาครีเอเตอร์") { Router.shared.go(.employerFind) } }.reading()
                    } else {
                        Text("เก็บไว้ \(page.items.count) คน กดดาวอีกครั้งเพื่อเอาออก ผู้ติดตามและยอดดูเป็นตัวเลขที่ครีเอเตอร์กรอกเอง").font(.app(.small)).foregroundStyle(.n700).padding(.horizontal, 4)
                        CreatorListCard(creators: page.items.map { var c = $0; c.saved = true; return c })
                    }
                } skeleton: { Card { RowSkeleton(rows: 3) }.reading() }
            } trailing: { RoundButton("plus", "หาครีเอเตอร์เพิ่ม", ink: true) { Router.shared.go(.employerFind) } }
        }
    }
}
