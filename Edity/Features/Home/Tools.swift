import SwiftUI

/// Every place of Edity, one press away.
struct Tool: Identifiable {
    let id: String
    let icon: DuoIcon
    let open: @MainActor () -> Void
    init(_ title: String, _ icon: DuoIcon, _ open: @escaping @MainActor () -> Void) { id = title; self.icon = icon; self.open = open }

    @MainActor private static func push(_ r: Route) -> @MainActor () -> Void { { Router.shared.go(r) } }
    /// screens that belong to an account ask a guest to sign in first
    @MainActor private static func mine(_ r: Route) -> @MainActor () -> Void { { Router.shared.needAccount { Router.shared.go(r) } } }

    @MainActor static let reference = Tool("ตามต้นแบบ", .reference) { Router.shared.openStudio(.init(mode: .reference)) }
    @MainActor static let brief = Tool("ให้ Edity คิดให้", .bolt) { Router.shared.openStudio(.init(mode: .brief)) }
    @MainActor static let editor = Tool("ตัดเอง", .scissors) { Router.shared.cover = .editor(.last) }
    @MainActor static let images = Tool("สร้างภาพ", .image, push(.images))
    @MainActor static let templates = Tool("เทมเพลต", .templates, push(.templates(category: nil)))
    @MainActor static let newTemplate = Tool("สร้างเทมเพลต", .post, push(.templateNew))
    @MainActor static let styles = Tool("สไตล์สำเร็จรูป", .layers, push(.stylePacks))
    @MainActor static let planner = Tool("แพลนเนอร์", .calendar, mine(.planner))
    @MainActor static let videos = Tool("คลังวิดีโอ", .folder, mine(.videos))
    @MainActor static let kit = Tool("มีเดียคิท", .card, mine(.kitSettings))
    @MainActor static let finance = Tool("การเงินและภาษี", .receipt, mine(.finance))
    @MainActor static let portfolio = Tool("ผลงาน", .stats, mine(.portfolio))
    @MainActor static let services = Tool("บริการของฉัน", .deal, mine(.services))
    @MainActor static let jobs = Tool("หางาน", .megaphone) { Router.shared.workSide = .take; Router.shared.go(to: .work) }
    @MainActor static let hire = Tool("จ้างครีเอเตอร์", .users) { Router.shared.workSide = .hire; Router.shared.go(to: .work) }
    @MainActor static let employer = Tool("พื้นที่นายจ้าง", .store, mine(.employer))
    @MainActor static let campaigns = Tool("แคมเปญ", .target, mine(.campaigns))
    @MainActor static let all = Tool("ดูทั้งหมด", .grid, push(.tools))

    @MainActor static let home = [reference, brief, editor, images, templates, planner, videos, all]
    @MainActor static let groups: [(String, [Tool])] = [
        ("ตัดต่อ", [reference, brief, editor, templates, newTemplate, styles]),
        ("ภาพ", [images]),
        ("จัดการงาน", [planner, videos, portfolio, finance]),
        ("รับงาน", [jobs, services, kit]),
        ("จ้างงาน", [hire, employer, campaigns]),
    ]
}

/// four icons in a row, eight on a wide page, in one card or on the ground
struct ToolGrid: View {
    let tools: [Tool]
    var onGround = false
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.widePage) private var wide

    var body: some View {
        let grid = LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: type.isAccessibilitySize ? wide ? 4 : 2 : wide && type < .xxLarge ? 8 : 4), spacing: 6) {
            ForEach(tools) { t in
                Button { t.open() } label: {
                    VStack(spacing: 8) { Duo(t.icon, 30); Text(t.id).font(.app(.small)).foregroundStyle(.ink).multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.85) }
                        .frame(maxWidth: .infinity, minHeight: 80, alignment: .top).padding(.top, 8).contentShape(.rect)
                }
                .buttonStyle(Press())
            }
        }
        if onGround { grid } else { grid.padding(.horizontal, 8).padding(.vertical, 10).cardSurface() }
    }
}

struct ToolsScreen: View {
    var body: some View {
        Screen("เครื่องมือทั้งหมด", spacing: 22) {
            ForEach(Tool.groups, id: \.0) { name, tools in
                VStack(alignment: .leading, spacing: 8) {
                    Text(name).font(.app(.heading, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                    ToolGrid(tools: tools, onGround: true)
                }
            }
        }
    }
}
