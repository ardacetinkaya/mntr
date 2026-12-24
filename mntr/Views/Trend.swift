import Charts
import SwiftUI

struct Trend: View {
    let points: [Point]
    let key: KeyPath<Point, Double?>
    let tint: Color
    var network = false

    // A missing value breaks the line, including gaps across sleep and wake.
    private func series(_ field: KeyPath<Point, Double?>, name: String, color: Color) -> some ChartContent {
        var group = 0
        let samples = points.map { point in
            if point[keyPath: field] == nil { group += 1 }
            return (point, "\(name)-\(point.segment)-\(group)")
        }
        return ForEach(samples, id: \.0.id) { point, line in
            if let value = point[keyPath: field] {
                LineMark(
                    x: .value("Time", point.date), y: .value(name, value), series: .value("Series", line)
                )
                .foregroundStyle(color)
                .lineStyle(StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
            }
        }
    }

    var body: some View {
        let end = points.last?.date ?? Date()
        let peak = points.map { max($0.down ?? 0, $0.up ?? 0) }.max() ?? 0
        Chart {
            series(key, name: network ? "Download" : "Usage", color: tint)
            if network { series(\.up, name: "Upload", color: .orange) }
        }
        .chartXScale(domain: end.addingTimeInterval(-60)...end)
        .chartYScale(domain: 0...(network ? max(1, peak * 1.05) : 100))
        .chartXAxis(.hidden).chartYAxis(.hidden)
        .frame(height: 32)
        .padding(.vertical, 3)
        .background(tint.opacity(0.07), in: RoundedRectangle(cornerRadius: 5))
        .clipped()
    }
}
