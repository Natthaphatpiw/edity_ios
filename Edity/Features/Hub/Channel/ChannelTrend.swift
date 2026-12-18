import Charts
import SwiftUI

/// One number over time: the line joins the days there are. A finger, or the up and down swipes of VoiceOver, reads one day;
/// the same numbers are in the list under it.
struct ChannelTrend: View {
    let points: [ChannelPoint]
    let metric: ChannelMetric
    @State private var at: Date?
    @State private var width: CGFloat = 0
    @State private var read: Int?

    private var picked: ChannelPoint? { at.flatMap { d in points.min { abs($0.date.timeIntervalSince(d)) < abs($1.date.timeIntervalSince(d)) } } }
    private func words(_ p: ChannelPoint) -> String { "\(Fmt.thai(p.day)) \(Fmt.number(p.value)) \(metric.unit)" }

    var body: some View {
        let ticks = ChannelNumbers.ticks(points.map(\.value)), named = ChannelNumbers.named(points, width: width)
        Chart {
            ForEach(points) { p in
                LineMark(x: .value("วัน", p.date), y: .value(metric.title, p.value)).foregroundStyle(Color.viz1).lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                // with many days only the last one is marked
                if points.count <= 31 || p == points.last { PointMark(x: .value("วัน", p.date), y: .value(metric.title, p.value)).foregroundStyle(Color.viz1).symbolSize(36) }
            }
            if let p = picked {
                RuleMark(x: .value("วัน", p.date)).foregroundStyle(Color.n300).lineStyle(StrokeStyle(lineWidth: 1))
                    .annotation(position: .top, spacing: 4, overflowResolution: .init(x: .fit(to: .chart), y: .fit(to: .chart))) { said(p) }
                PointMark(x: .value("วัน", p.date), y: .value(metric.title, p.value)).foregroundStyle(Color.viz1).symbolSize(110)
            }
        }
        .chartXScale(domain: (points.first?.date ?? .now)...(points.last?.date ?? .now))
        .chartYScale(domain: (ticks.first ?? 0)...(ticks.last ?? 1))
        .chartXAxis {
            AxisMarks(values: named.map(\.date)) { v in
                // a name starts at its day: it is moved to stand under it, and those at the ends stay within the line
                let end = v.index == v.count - 1, part: CGFloat = end || v.index == 0 && named.first == points.first ? 0 : 0.5
                AxisValueLabel(anchor: end ? .topTrailing : .topLeading, collisionResolution: .disabled, horizontalSpacing: 0) { if let d = v.as(Date.self) { small(Fmt.thai(d)).fixedSize().visualEffect { c, g in c.offset(x: -g.size.width * part) } } }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: ticks) { v in
                AxisGridLine().foregroundStyle(Color.hairline)
                AxisValueLabel { if let n = v.as(Double.self) { small(ChannelNumbers.tick(n, of: ticks)) } }
            }
        }
        .chartXSelection(value: $at)
        .chartPlotStyle { $0.onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 } }
        .frame(height: 220)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("กราฟ\(metric.title) \(points.first.map { Fmt.thai($0.day) } ?? "") ถึง \(points.last.map { Fmt.thai($0.day) } ?? "")")
        .accessibilityValue((read.flatMap { points.indices.contains($0) ? points[$0] : nil } ?? points.last).map(words) ?? "")
        .accessibilityHint("ปัดขึ้นหรือลงเพื่อฟังทีละวัน")
        .accessibilityAdjustableAction { way in
            let now = read ?? points.count - 1
            read = min(max(way == .increment ? now + 1 : now - 1, 0), points.count - 1)
        }
    }

    private func small(_ s: String) -> some View { Text(s).font(.app(.tiny)).monospacedDigit().foregroundStyle(.ink2).lineLimit(1).dynamicTypeSize(...DynamicTypeSize.xxLarge) }
    private func said(_ p: ChannelPoint) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(Fmt.thai(p.day)).font(.app(.tiny)).foregroundStyle(.ink2)
            Text("\(Fmt.number(p.value)) \(metric.unit)").font(.app(.small, .semibold)).monospacedDigit().foregroundStyle(.ink)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .padding(.horizontal, 12).padding(.vertical, 8).background(.white, in: .rect(cornerRadius: 12, style: .continuous)).lift()
    }
}
