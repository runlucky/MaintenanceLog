import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct OdometerConflictTests {
    private let records: [Record] = [
        .refueling(Refueling(date: day(10), odometer: 1_000, liters: 5)),
        .maintenance(Maintenance(date: day(15), title: "洗車")),
        .maintenance(Maintenance(date: day(20), title: "オイル交換", odometer: 2_000)),
        .inspection(Inspection(kind: .oneYear, date: day(30), odometer: 3_000)),
    ]
    private let sameDayRecords = [(18, 1_000), (9, 1_200)].map {
        Record.refueling(Refueling(date: day(0).addingTimeInterval($0.0 * 3_600), odometer: $0.1, liters: 5))
    }

    private func maintenance(_ odometer: Int, on date: Date) -> Record { .maintenance(Maintenance(date: date, title: "点検", odometer: odometer)) }

    @Test(arguments: [1_000, 1_500, 2_000]) func 前後の記録のあいだなら食い違わない(_ odometer: Int) {
        // arrange
        let maintenance = maintenance(odometer, on: day(16))

        // act
        let conflict = OdometerConflict(maintenance, among: records)

        // assert
        #expect(conflict == nil)
    }

    @Test func すぐ前の記録より小さいと食い違う() throws {
        // arrange
        let maintenance = maintenance(1_999, on: day(25))

        // act
        let conflict = try #require(OdometerConflict(maintenance, among: records))

        // assert
        #expect(conflict.odometer == 2_000)
        #expect(conflict.date == day(20))
        #expect(conflict.isEarlier)
    }

    @Test func すぐ後の記録より大きいと食い違う() throws {
        // arrange
        let maintenance = maintenance(1_001, on: day(5))

        // act
        let conflict = try #require(OdometerConflict(maintenance, among: records))

        // assert
        #expect(conflict.odometer == 1_000)
        #expect(conflict.date == day(10))
        #expect(!conflict.isEarlier)
    }

    @Test func いちばん新しい日付で前より大きければ食い違わない() {
        // arrange
        let maintenance = maintenance(9_999, on: day(40))

        // act
        let conflict = OdometerConflict(maintenance, among: records)

        // assert
        #expect(conflict == nil)
    }

    @Test func 比べる記録がなければ食い違わない() {
        // act
        let conflict = OdometerConflict(records[0], among: [])

        // assert
        #expect(conflict == nil)
    }

    @Test(arguments: [(100, 40), (49_500, 7)]) func メーターを交換しても日付がいちばん近い記録と比べる(_ odometer: Int, _ number: Int) {
        // arrange
        let records = [(30, 60), (20, 40), (10, 50_000), (5, 49_000)].map { Record.refueling(Refueling(date: day($0.0), odometer: $0.1, liters: 5)) }
        let maintenance = maintenance(odometer, on: day(number))

        // act
        let conflict = OdometerConflict(maintenance, among: records)

        // assert
        #expect(conflict == nil)
    }

    @Test(arguments: [0, 1]) func 同じ日の記録とは比べない(_ index: Int) {
        // act
        let conflict = OdometerConflict(sameDayRecords[index], among: sameDayRecords)

        // assert
        #expect(conflict == nil)
    }

    @Test(arguments: [false, true]) func 前の日に複数の記録があれば大きいほうと比べる(_ isReversed: Bool) {
        // arrange
        let next = Record.refueling(Refueling(date: day(1), odometer: 1_100, liters: 5))

        // act
        let conflict = OdometerConflict(next, among: isReversed ? sameDayRecords.reversed() : sameDayRecords)

        // assert
        #expect(conflict?.odometer == 1_200)
    }

    @Test(arguments: [2, 1]) func 自分自身や走行距離のない記録とは比べない(_ index: Int) {
        // act
        let conflict = OdometerConflict(records[index], among: records)

        // assert
        #expect(conflict == nil)
    }
}
