import Foundation
import Observation

@Observable final class StatsViewState {
    var year: Int
    var trend: FuelEconomy.Trend {
        didSet { dependencies.defaults?.set(trend.rawValue, forKey: "trend") }
    }
    private let vehicleID: Vehicle.ID
    private let dependencies: Dependencies

    init(_ dependencies: Dependencies, of vehicleID: Vehicle.ID) {
        self.dependencies = dependencies
        self.vehicleID = vehicleID
        year = Calendar.gregorian.component(.year, from: dependencies.now())
        trend = dependencies.defaults?.string(forKey: "trend").flatMap(FuelEconomy.Trend.init) ?? .average
    }

    private var recordKinds: [RecordKind] { dependencies.store.vehicle(vehicleID)?.kind.recordKinds ?? [] }

    struct FuelChart {
        let points: [FuelEconomy.Point]
        let line: [FuelEconomy.TrendPoint]
    }

    /// 給油しない乗り物ではnil
    var fuelChart: FuelChart? {
        guard recordKinds.contains(.refueling) else { return nil }
        let economy = FuelEconomy(dependencies.store.refuelings(of: vehicleID))
        return FuelChart(points: economy.points, line: economy.line(trend))
    }

    struct Costs {
        /// 新しい順
        let years: [Int]
        let total: Int
        let amounts: [(kind: RecordKind, amount: Int)]
    }

    /// 選んだ年の維持費。付けられなくなった種類の記録も、残っていれば含める
    var costs: Costs {
        let cost = RunningCost(dependencies.store.records(of: vehicleID))
        let kinds = cost.kinds.union(recordKinds)
        return Costs(
            years: cost.years.union([year, Calendar.gregorian.component(.year, from: dependencies.now())]).sorted(by: >), total: cost.total(in: year),
            amounts: RecordKind.allCases.filter(kinds.contains).map { ($0, cost.amount($0, in: year)) }
        )
    }
}
