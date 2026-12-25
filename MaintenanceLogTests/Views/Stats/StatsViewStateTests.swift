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

    /// 燃費が40km/Lと50km/Lになる給油
    private func saveRefuelings() throws {
        for (number, liters) in [5.0, 5, 4].enumerated() {
            try dependencies.store.save(Refueling(date: day(number - 10), odometer: 1_000 + number * 200, liters: liters), of: bike.id)
        }
    }

    // MARK: 燃費

    @Test func 給油から燃費の点と線を作る() throws {
        // arrange
        try saveRefuelings()

        // act
        let state = StatsViewState(dependencies, of: bike.id)

        // assert
        let chart = try #require(state.fuelChart)
        #expect(chart.points.map(\.kilometersPerLiter) == [40, 50])
        #expect(chart.line.map(\.kilometersPerLiter) == [40, 400.0 / 9])
    }

    @Test func 線を移動中央値に変えられる() throws {
        // arrange
        try saveRefuelings()
        let state = StatsViewState(dependencies, of: bike.id)

        // act
        state.trend = .median

        // assert
        #expect(state.fuelChart?.line.map(\.kilometersPerLiter) == [40, 45])
    }

    @Test func 選んだ線を覚えている() throws {
        // arrange
        let dependencies = try Dependencies.test(defaults: .empty())
        let state = StatsViewState(dependencies, of: bike.id)

        // act
        state.trend = .median

        // assert
        #expect(StatsViewState(dependencies, of: bike.id).trend == .median)
    }

    @Test func 給油しない乗り物では燃費を出さない() throws {
        // arrange
        let bicycle = Vehicle(name: "自転車", kind: .bicycle)
        try dependencies.store.save(bicycle)

        // act
        let state = StatsViewState(dependencies, of: bicycle.id)

        // assert
        #expect(state.fuelChart == nil)
        #expect(state.costs.amounts.map(\.kind) == [.maintenance])
    }

    // MARK: 維持費

    @Test func 最初は今年の維持費を出す() throws {
        // arrange
        try dependencies.store.save(Maintenance(date: day(-800), title: "タイヤ交換", amount: 18_000), of: bike.id)

        // act
        let state = StatsViewState(dependencies, of: bike.id)

        // assert
        #expect(state.year == 2026)
        #expect(state.costs.years == [2026, 2024])
        #expect(state.costs.total == 0)
    }

    @Test func 記録のある年の維持費に切り替えられる() throws {
        // arrange
        try dependencies.store.save(Maintenance(date: day(-800), title: "タイヤ交換", amount: 18_000), of: bike.id)
        let state = StatsViewState(dependencies, of: bike.id)

        // act
        state.year = 2024

        // assert
        #expect(state.costs.total == 18_000)
        #expect(state.costs.amounts.map(\.amount) == [0, 18_000, 0])
        #expect(state.costs.years == [2026, 2024])
    }

    @Test func 種類を変えても前の種類の記録は維持費に残る() throws {
        // arrange
        try dependencies.store.save(Refueling(date: day(-1), odometer: 100, liters: 5, amount: 900), of: bike.id)
        let state = StatsViewState(dependencies, of: bike.id)
        var bicycle = bike
        bicycle.kind = .bicycle

        // act
        try dependencies.store.save(bicycle)

        // assert
        #expect(state.costs.amounts.map(\.kind) == [.refueling, .maintenance])
    }
}
