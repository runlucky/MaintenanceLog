import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct OdometerConflictTests {
    private var records: [Record] {
        [
            .refueling(Refueling(date: day(10), odometer: 1_000, liters: 5)),
            .maintenance(Maintenance(date: day(15), title: "洗車")),
            .maintenance(Maintenance(date: day(20), title: "オイル交換", odometer: 2_000)),
            .inspection(Inspection(kind: .oneYear, date: day(30), odometer: 3_000)),
        ]
    }

    private func conflict(_ odometer: Int, on date: Date) -> OdometerConflict? {
        OdometerConflict(.maintenance(Maintenance(date: date, title: "点検", odometer: odometer)), among: records)
    }

    @Test(arguments: [1_000, 1_500, 2_000]) func 前後の記録のあいだなら食い違わない(_ odometer: Int) {
        #expect(conflict(odometer, on: day(16)) == nil)
    }

    @Test func すぐ前の記録より小さいと食い違う() throws {
        let conflict = try #require(conflict(1_999, on: day(25)))
        #expect(conflict.odometer == 2_000)
        #expect(conflict.date == day(20))
        #expect(conflict.isEarlier)
    }

    @Test func すぐ後の記録より大きいと食い違う() throws {
        let conflict = try #require(conflict(1_001, on: day(5)))
        #expect(conflict.odometer == 1_000)
        #expect(conflict.date == day(10))
        #expect(!conflict.isEarlier)
    }

    @Test func 比べる記録がなければ食い違わない() {
        #expect(conflict(9_999, on: day(40)) == nil)
        #expect(OdometerConflict(records[0], among: []) == nil)
    }

    @Test func メーターを交換しても日付がいちばん近い記録と比べる() {
        let records = [(30, 60), (20, 40), (10, 50_000), (5, 49_000)].map { Record.refueling(Refueling(date: day($0.0), odometer: $0.1, liters: 5)) }
        let conflict = { (odometer: Int, date: Date) in OdometerConflict(.maintenance(Maintenance(date: date, title: "洗車", odometer: odometer)), among: records) }
        #expect(conflict(100, day(40)) == nil)
        #expect(conflict(49_500, day(7)) == nil)
    }

    @Test func 同じ日の記録とは比べない() {
        let records = [(18, 1_000), (9, 1_200)].map { Record.refueling(Refueling(date: day(0).addingTimeInterval($0.0 * 3_600), odometer: $0.1, liters: 5)) }
        #expect(OdometerConflict(records[0], among: records) == nil)
        #expect(OdometerConflict(records[1], among: records) == nil)
        let next = Record.refueling(Refueling(date: day(1), odometer: 1_100, liters: 5))
        #expect(OdometerConflict(next, among: records)?.odometer == 1_200)
        #expect(OdometerConflict(next, among: records.reversed())?.odometer == 1_200)
    }

    @Test func 自分自身や走行距離のない記録とは比べない() {
        #expect(OdometerConflict(records[2], among: records) == nil)
        #expect(OdometerConflict(records[1], among: records) == nil)
    }
}
