import SwiftUI

/// The work tab: jobs to take on one side, people and services to hire on the other.
struct WorkScreen: View {
    @State private var router = Router.shared
    @State private var jobs = JobBoard()
    @State private var hire = HireBoard()
    @State private var searching = false
    @FocusState private var typing: Bool

    private var query: Binding<String> { router.workSide == .take ? $jobs.q : $hire.q }

    var body: some View {
        TabScreen("งาน", wide: true, refresh: { if router.workSide == .take { await jobs.reload() } else { await hire.look() } }) {
            Segmented([(WorkSide.take, "รับงาน"), (.hire, "จ้างงาน")], value: $router.workSide).reading()
            if searching || !query.wrappedValue.isEmpty {
                SearchField(text: query, prompt: router.workSide == .take ? "ค้นหา เช่น เซรั่ม, ร้านอาหาร" : "ค้นหา เช่น สกินแคร์, รีวิวอาหาร").focused($typing)
                    .reading().transition(.slides(from: .top))
            }
            if router.workSide == .take { JobsPane(board: jobs).reading() } else { HirePane(board: hire) }
        } trailing: {
            RoundButton(searching ? "xmark" : "magnifyingglass", searching ? "ปิดการค้นหา" : "ค้นหา") {
                withAnimation(.move) { searching.toggle() }
                if searching { typing = true } else { typing = false; query.wrappedValue = "" }
            }
            // the feed of posts has its own line to start one
            if router.workSide == .hire { RoundButton("plus", "ลงประกาศงาน", ink: true) { router.needAccount { router.go(.jobNew) } } }
        }
        .onChange(of: router.workSide) { _, _ in typing = false; searching = !query.wrappedValue.isEmpty }
    }
}
