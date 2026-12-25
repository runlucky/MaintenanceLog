import Foundation

/// 給油の記録から計算した燃費
nonisolated struct FuelEconomy: Sendable {
    struct Point: Identifiable, Hashable, Sendable {
        let id: Refueling.ID
        let date: Date
        let distance: Int
        let liters: Double
        var kilometersPerLiter: Double { Double(distance) / liters }
    }

    enum Trend: String, CaseIterable, Sendable { case average, median }

    struct TrendPoint: Identifiable, Hashable, Sendable {
        let id: Refueling.ID
        let date: Date
        let kilometersPerLiter: Double
    }

    /// 燃費を出せた給油。古い順
    let points: [Point]

    init(_ refuelings: [Refueling]) {
        let sorted = refuelings.sorted { ($0.date, $0.odometer) < ($1.date, $1.odometer) }
        points = zip(sorted, sorted.dropFirst()).compactMap { previous, current in
            guard previous.odometer < current.odometer, 0 < current.liters else { return nil }
            return Point(id: current.id, date: current.date, distance: current.odometer - previous.odometer, liters: current.liters)
        }
    }

    func kilometersPerLiter(of id: Refueling.ID) -> Double? {
        points.first { $0.id == id }?.kilometersPerLiter
    }

    /// それぞれの給油日からさかのぼった1年分で計算する
    func line(_ trend: Trend) -> [TrendPoint] {
        points.enumerated().map { index, point in
            let start = Calendar.gregorian.date(byAdding: .year, value: -1, to: point.date) ?? .distantPast
            let year = points[...index].filter { start < $0.date }
            let value = switch trend {
            case .average: Double(year.map(\.distance).reduce(0, +)) / year.map(\.liters).reduce(0, +)
            case .median: median(year.map(\.kilometersPerLiter))
            }
            return TrendPoint(id: point.id, date: point.date, kilometersPerLiter: value)
        }
    }

    private func median(_ values: [Double]) -> Double {
        let sorted = values.sorted()
        return (sorted[(sorted.count - 1) / 2] + sorted[sorted.count / 2]) / 2
    }
}
