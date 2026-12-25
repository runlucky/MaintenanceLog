import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct RunningCostTests {
    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
        DateComponents(calendar: .gregorian, year: year, month: month, day: day, hour: hour).date!
    }

    @Test func 払った額を年と種類ごとに合計する() {
        // arrange
        let records: [Record] = [
            .refueling(Refueling(date: date(2026, 1, 1, hour: 0), odometer: 100, liters: 10, amount: 1_800)),
            .refueling(Refueling(date: date(2026, 12, 31, hour: 23), odometer: 200, liters: 10, amount: 1_700)),
            .refueling(Refueling(date: date(2026, 6, 1), odometer: 150, liters: 10)),
            .maintenance(Maintenance(date: date(2026, 5, 1), title: "自動車税", amount: 6_000)),
            .inspection(Inspection(kind: .oneYear, date: date(2026, 4, 1), amount: 20_000)),
            .maintenance(Maintenance(date: date(2025, 12, 31, hour: 23), title: "タイヤ", amount: 30_000)),
            .maintenance(Maintenance(date: date(2027, 1, 1, hour: 0), title: "保険", amount: 40_000)),
        ]

        // act
        let cost = RunningCost(records)

        // assert
        #expect(cost.years == [2025, 2026, 2027])
        #expect(RecordKind.allCases.map { cost.amount($0, in: 2026) } == [3_500, 6_000, 20_000])
        #expect(cost.total(in: 2026) == 29_500)
        #expect(cost.total(in: 2025) == 30_000)
    }

    @Test func 記録がない年はゼロ() {
        // act
        let cost = RunningCost([])

        // assert
        #expect(cost.years.isEmpty && cost.kinds.isEmpty)
        #expect(cost.total(in: 2026) == 0)
        #expect(cost.amount(.refueling, in: 2026) == 0)
    }
}
