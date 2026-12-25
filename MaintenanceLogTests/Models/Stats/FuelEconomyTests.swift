import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct FuelEconomyTests {
    private func refueling(_ year: Int, _ month: Int, _ day: Int, odometer: Int, liters: Double) -> Refueling {
        Refueling(date: DateComponents(calendar: .gregorian, year: year, month: month, day: day).date!, odometer: odometer, liters: liters)
    }

    // MARK: 給油ごとの燃費

    @Test func 一つ前の給油との差から計算する() {
        // arrange
        let refuelings = [
            refueling(2026, 1, 1, odometer: 1_000, liters: 9),
            refueling(2026, 1, 10, odometer: 1_300, liters: 10),
            refueling(2026, 1, 20, odometer: 1_700, liters: 8),
        ]

        // act
        let economy = FuelEconomy(refuelings.shuffled())

        // assert
        #expect(economy.points.map(\.kilometersPerLiter) == [30, 50])
        #expect(economy.kilometersPerLiter(of: refuelings[0].id) == nil)
        #expect(economy.kilometersPerLiter(of: refuelings[2].id) == 50)
    }

    @Test func 走行距離が増えていない給油は燃費を出さない() {
        // arrange
        let refuelings = [
            refueling(2026, 1, 1, odometer: 1_000, liters: 9),
            refueling(2026, 1, 10, odometer: 1_000, liters: 10),
            refueling(2026, 1, 20, odometer: 900, liters: 10),
            refueling(2026, 1, 30, odometer: 1_200, liters: 10),
        ]

        // act
        let economy = FuelEconomy(refuelings)

        // assert
        #expect(economy.points.map(\.id) == [refuelings[3].id])
    }

    @Test func 同じ日の給油は走行距離の順に数える() {
        // arrange
        let refuelings = [
            Refueling(date: day(0), odometer: 1_300, liters: 5),
            Refueling(date: day(0), odometer: 1_100, liters: 5),
            Refueling(date: day(-9), odometer: 1_000, liters: 5),
        ]

        // act
        let economy = FuelEconomy(refuelings)

        // assert
        #expect(economy.points.map(\.distance) == [100, 200])
    }

    @Test(arguments: [0, 1]) func 給油が一回以下なら何も出さない(_ count: Int) {
        // arrange
        let refuelings = Array(repeating: refueling(2026, 1, 1, odometer: 1_000, liters: 9), count: count)

        // act
        let economy = FuelEconomy(refuelings)

        // assert
        #expect(economy.points.isEmpty)
        #expect(economy.line(.average).isEmpty)
        #expect(economy.line(.median).isEmpty)
    }

    // MARK: 線

    @Test func 移動平均は距離の合計を給油量の合計で割る() {
        // arrange
        let economy = FuelEconomy([
            refueling(2026, 1, 1, odometer: 1_000, liters: 9),
            refueling(2026, 1, 10, odometer: 1_300, liters: 10),
            refueling(2026, 1, 20, odometer: 1_400, liters: 2),
        ])

        // act
        let line = economy.line(.average)

        // assert
        #expect(line.map(\.kilometersPerLiter) == [30, 400 / 12])
    }

    @Test func 移動中央値は給油ごとの燃費の中央値() {
        // arrange
        let economy = FuelEconomy([
            refueling(2026, 1, 1, odometer: 0, liters: 9),
            refueling(2026, 1, 10, odometer: 300, liters: 10),
            refueling(2026, 1, 20, odometer: 400, liters: 10),
            refueling(2026, 1, 30, odometer: 900, liters: 10),
        ])

        // act
        let line = economy.line(.median)

        // assert
        #expect(line.map(\.kilometersPerLiter) == [30, 20, 30])
    }

    @Test(arguments: FuelEconomy.Trend.allCases) func 一年より前の給油は線に含めない(_ trend: FuelEconomy.Trend) {
        // arrange
        let economy = FuelEconomy([
            refueling(2025, 1, 1, odometer: 0, liters: 10),
            refueling(2025, 2, 1, odometer: 100, liters: 10),
            refueling(2026, 1, 31, odometer: 300, liters: 10),
            refueling(2026, 2, 1, odometer: 600, liters: 10),
        ])

        // act
        let line = economy.line(trend)

        // assert
        #expect(line.map(\.kilometersPerLiter) == [10, 15, 25])
    }

    @Test func 同じ日のあとの給油は線に含めない() {
        // arrange
        let economy = FuelEconomy([
            refueling(2026, 1, 1, odometer: 1_000, liters: 9),
            refueling(2026, 1, 10, odometer: 1_300, liters: 10),
            refueling(2026, 1, 10, odometer: 1_400, liters: 2),
        ])

        // act
        let line = economy.line(.average)

        // assert
        #expect(line.map(\.kilometersPerLiter) == [30, 400 / 12])
    }
}
