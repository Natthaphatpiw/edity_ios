import Foundation

/// One line of the list of projects: one of this phone, one that is only in the account, or one that is in both.
struct ProjectLine: Identifiable, Equatable {
    let id: String
    var name = ""
    var changed = Date.distantPast
    var duration = 0.0
    var cover: Data?
    /// the timeline is on this phone
    var here = true
    /// files that are not
    var gaps = 0
    /// in the account
    var kept = false
    var dirty = false
    var keepFiles = false
    var stay: Projects.Stay?
    var files = 0
    /// how many of them the account has
    var filesKept = 0
    /// where the account's version was made
    var device = ""
}

/// Where a project is kept and how far that has come, in the words the website uses.
struct ProjectStanding: Equatable {
    var text: String
    var bad = false

    static func of(_ p: ProjectLine, _ state: ProjectSync.State, moving: ProjectSync.Moving? = nil, waiting: Bool = false, max: Int = 0) -> ProjectStanding {
        if let m = moving { return .init(text: "\(m.to == .account ? "กำลังอัปโหลดไฟล์" : "กำลังโหลดไฟล์") \(Int((m.part * 100).rounded()))%") }
        if waiting { return .init(text: "รอ Wi-Fi") }
        if p.here, p.gaps > 0 { return .init(text: "ไฟล์ยังไม่ครบ ขาด \(p.gaps) ไฟล์", bad: true) }
        if state == .off { return .init(text: "อยู่ในเครื่องนี้") }
        if !p.here { return .init(text: p.device.isEmpty ? "อยู่ในบัญชี" : "ตัดล่าสุดบน \(p.device.replacingOccurrences(of: "เว็บบน ", with: ""))") }
        if p.stay == .plan { return .init(text: max > 0 ? "อยู่ในเครื่องนี้ บัญชีเก็บครบ \(max) โปรเจกต์แล้ว" : "อยู่ในเครื่องนี้") }
        if p.stay == .big { return .init(text: "อยู่ในเครื่องนี้ โปรเจกต์ใหญ่เกินที่บัญชีเก็บได้") }
        if state == .offline, p.dirty { return .init(text: "อยู่ในเครื่องนี้ รอเชื่อมต่อ") }
        if p.dirty { return .init(text: p.kept || state == .going ? "กำลังซิงก์" : "อยู่ในเครื่องนี้") }
        if !p.kept { return .init(text: "อยู่ในเครื่องนี้") }
        if p.stay == .storage { return .init(text: "ซิงก์แล้ว แต่พื้นที่ไม่พอเก็บไฟล์", bad: true) }
        return .init(text: p.keepFiles && p.filesKept < p.files ? "ซิงก์แล้ว ไฟล์ยังขึ้นไม่ครบ" : "ซิงก์แล้ว")
    }
}

extension ProjectSync {
    /// the last change first
    func lines(_ shelf: Projects) -> [ProjectLine] {
        (shelf.cards.map(line) + cloud.filter { shelf.card($0.id) == nil }.map { c in
            ProjectLine(id: c.id, name: c.name, changed: Fmt.date(c.updatedAt) ?? .distantPast, duration: c.duration, cover: c.thumb.flatMap(ProjectThumb.read), here: false, kept: true, keepFiles: c.keepFiles, files: Int(c.files), filesKept: Int(c.filesKept), device: c.device)
        }).sorted { $0.changed > $1.changed }
    }

    func line(_ c: Projects.Card) -> ProjectLine {
        let theirs = cloud.first { $0.id == c.id }
        return ProjectLine(id: c.id, name: c.name, changed: c.changed, duration: c.duration, cover: c.cover, gaps: c.files.count { !here.contains($0) }, kept: c.base > 0 || theirs != nil, dirty: c.dirty, keepFiles: c.keepFiles, stay: c.stay, files: c.files.count, filesKept: Int(theirs?.filesKept ?? 0), device: theirs?.device ?? "")
    }

    func standing(_ p: ProjectLine) -> ProjectStanding { .of(p, on ? (state == .off ? .going : state) : .off, moving: moving[p.id], waiting: waiting.contains(p.id), max: max) }
}
