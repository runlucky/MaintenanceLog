import Charts
import SwiftUI

/// 給油ごとの燃費を点で、過去1年の移動平均か移動中央値を線で出すグラフ。1年分を表示し、横に動かすと前の年が見える
struct FuelEconomyChartView: View {
    let points: [FuelEconomy.Point]
    let line: [FuelEconomy.TrendPoint]
    let trend: FuelEconomy.Trend
    @State private var selectedDate: Date? = nil

    var body: some View {
        let selected = selectedDate.flatMap { date in points.min { abs($0.date.distance(to: date)) < abs($1.date.distance(to: date)) } }
        VStack(alignment: .leading, spacing: 16) {
            FuelEconomySummaryView(selected: selected, latest: line.last, trend: trend)
            Chart {
                ForEach(points) { point in
                    PointMark(x: .value("日付", point.date), y: .value("燃費", point.kilometersPerLiter))
                        .foregroundStyle(by: .value("種類", eachTime))
                        .symbolSize(36)
                        .accessibilityLabel(Text(point.date, format: .dateTime.year().month().day()))
                        .accessibilityValue(Text("\(point.kilometersPerLiter, format: .number.precision(.fractionLength(1))) km/L"))
                }
                ForEach(line) { point in
                    LineMark(x: .value("日付", point.date), y: .value("燃費", point.kilometersPerLiter))
                        .foregroundStyle(by: .value("種類", String(localized: trend.title)))
                        .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                        .accessibilityHidden(true)
                }
                if let selected {
                    RuleMark(x: .value("日付", selected.date))
                        .foregroundStyle(Color.secondary)
                        .lineStyle(StrokeStyle(lineWidth: 1))
                    PointMark(x: .value("日付", selected.date), y: .value("燃費", selected.kilometersPerLiter))
                        .foregroundStyle(Color.primary)
                        .symbolSize(90)
                }
            }
            .chartForegroundStyleScale([eachTime: Color.secondary, String(localized: trend.title): Color.accentColor])
            .chartYScale(domain: .automatic(includesZero: false))
            .chartXScale(domain: range)
            .chartXAxis {
                if visibleLength < year / 6 {
                    AxisMarks(values: .stride(by: .day, count: max(Int(visibleLength / day / 4), 1))) {
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.month().day())
                    }
                } else {
                    AxisMarks(values: months) { value in
                        AxisGridLine()
                        if let date = value.as(Date.self) {
                            AxisValueLabel { Text(date, format: Calendar.current.component(.month, from: date) == 1 ? .dateTime.year() : .dateTime.month()) }
                        }
                    }
                }
            }
            .chartScrollableAxes(.horizontal)
            .chartXVisibleDomain(length: visibleLength)
            .chartScrollPosition(initialX: range.upperBound.addingTimeInterval(-visibleLength))
            .chartXSelection(value: $selectedDate)
            .frame(height: 240)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        .padding(.vertical, 8)
    }

    private let eachTime = String(localized: "給油ごと")
    private let day: TimeInterval = 86_400
    private let year: TimeInterval = 365 * 86_400

    /// 端の点が欠けないように、前後に余白を付ける
    private var range: ClosedRange<Date> {
        let first = points.first?.date ?? .now
        let last = points.last?.date ?? .now
        let margin = max(min(last.timeIntervalSince(first), year) * 0.04, day)
        return first.addingTimeInterval(-margin)...last.addingTimeInterval(margin)
    }

    /// 目盛りを付ける月の初日。3か月おきでも、年を出す1月が必ず入るように、年の初めから数える
    private var months: [Date] {
        let start = Calendar.current.dateInterval(of: .year, for: range.lowerBound)?.start ?? range.lowerBound
        return Array(Calendar.current.dates(byAdding: .month, value: visibleLength < year / 2 ? 1 : 3, startingAt: start, in: start..<range.upperBound))
    }

    private var visibleLength: TimeInterval { min(range.upperBound.timeIntervalSince(range.lowerBound), year) }
}

/// グラフの上に出す数字。点を選んでいるあいだは、その給油の値に変わる
private struct FuelEconomySummaryView: View {
    let selected: FuelEconomy.Point?
    let latest: FuelEconomy.TrendPoint?
    let trend: FuelEconomy.Trend

    var body: some View {
        VStack(alignment: .leading) {
            Group {
                if let selected { Text(selected.date, format: .dateTime.year().month().day()) } else { Text("過去1年の\(Text(trend.title))") }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            if let value = selected?.kilometersPerLiter ?? latest?.kilometersPerLiter {
                Text("\(value, format: .number.precision(.fractionLength(1))) km/L")
                    .font(.title2.bold())
            }
            Group {
                if let selected { Text("\(selected.distance) km ÷ \(selected.liters, format: .number) L") } else { Text("グラフに触れると、給油ごとの値が出ます。") }
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
    }
}
