import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct StatsViewStateTests {
    private let dependencies: Dependencies
    private let bike = Vehicle(name: "CB150R")

    init() throws {
        dependencies = try .test()
        try dependencies.store.save(bike)
    }

    @Test func 給油から燃費の点と線を作る() throws {
        for (number, liters) in [5.0, 5, 4].enumerated() {
            try dependencies.store.save(Refueling(date: day(number - 10), odometer: 1_000 + number * 200, liters: liters), of: bike.id)
        }
        let state = StatsViewState(dependencies, of: bike.id)
        let chart = try #require(state.fuelChart)
        #expect(chart.points.map(\.kilometersPerLiter) == [40, 50])
        #expect(chart.line.map(\.kilometersPerLiter) == [40, 400.0 / 9])
        state.trend = .median
        #expect(state.fuelChart?.line.map(\.kilometersPerLiter) == [40, 45])
    }

    @Test func 選んだ線を覚えている() throws {
        let dependencies = try Dependencies.test(defaults: .empty())
        StatsViewState(dependencies, of: bike.id).trend = .median
        #expect(StatsViewState(dependencies, of: bike.id).trend == .median)
    }

    @Test func 給油しない乗り物では燃費を出さない() throws {
        let bicycle = Vehicle(name: "自転車", kind: .bicycle)
        try dependencies.store.save(bicycle)
        let state = StatsViewState(dependencies, of: bicycle.id)
        #expect(state.fuelChart == nil)
        #expect(state.costs.amounts.map(\.kind) == [.maintenance])
    }

    @Test func 記録のある年と今年の維持費を見られる() throws {
        try dependencies.store.save(Maintenance(date: day(-800), title: "タイヤ交換", amount: 18_000), of: bike.id)
        let state = StatsViewState(dependencies, of: bike.id)
        #expect(state.year == 2026)
        #expect(state.costs.years == [2026, 2024])
        #expect(state.costs.total == 0)
        state.year = 2024
        #expect(state.costs.total == 18_000)
        #expect(state.costs.amounts.map(\.amount) == [0, 18_000, 0])
        #expect(state.costs.years == [2026, 2024])
    }

    @Test func 種類を変えても前の種類の記録は維持費に残る() throws {
        try dependencies.store.save(Refueling(date: day(-1), odometer: 100, liters: 5, amount: 900), of: bike.id)
        var bicycle = bike
        bicycle.kind = .bicycle
        try dependencies.store.save(bicycle)
        #expect(StatsViewState(dependencies, of: bike.id).costs.amounts.map(\.kind) == [.refueling, .maintenance])
    }
}
