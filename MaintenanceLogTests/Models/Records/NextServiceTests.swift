import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct NextServiceTests {
    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 10) -> Date {
        DateComponents(calendar: .gregorian, year: year, month: month, day: day, hour: hour).date!
    }

    // MARK: 法定点検

    @Test func 完了した最新の点検の一年後で種類は交互になる() {
        // arrange
        let last = Inspection(kind: .twoYear, date: date(2026, 4, 10), isCompleted: true)
        let inspections = [
            Inspection(kind: .oneYear, date: date(2025, 4, 1), isCompleted: true), last, Inspection(kind: .oneYear, date: date(2026, 12, 1)),
        ]

        // act
        let next = NextService(after: inspections, on: date(2026, 12, 23))

        // assert
        #expect(next == NextService(id: Record.ID(kind: .inspection, value: last.id), last: last.date, subject: .inspection(.oneYear), date: date(2027, 4, 10), odometer: nil))
    }

    @Test(arguments: [[], [Inspection(kind: .oneYear, date: day(-266))]]) func 完了した点検がなければ次回は出さない(_ inspections: [Inspection]) {
        // act
        let next = NextService(after: inspections, on: date(2026, 12, 23))

        // assert
        #expect(next == nil)
    }

    @Test(arguments: [(9, InspectionKind.oneYear), (10, .twoYear)]) func 二年点検のあとの一年点検を飛ばしたら二年点検にする(_ day: Int, _ expected: InspectionKind) {
        // arrange
        let last = Inspection(kind: .twoYear, date: date(2026, 4, 10), isCompleted: true)

        // act
        let next = NextService(after: [last], on: date(2027, 10, day))

        // assert
        #expect(next?.subject == .inspection(expected))
    }

    @Test func 次の法定点検はうるう日をはさんでも同じ月日になる() {
        // arrange
        let last = Inspection(kind: .oneYear, date: date(2027, 4, 10), isCompleted: true)

        // act
        let next = NextService(after: [last], on: date(2027, 5, 1))

        // assert
        #expect(next?.date == date(2028, 4, 10))
    }

    // MARK: 定期交換

    @Test func 目安の距離と期間を足す() {
        // arrange
        let oil = Maintenance(date: date(2026, 1, 31), title: "オイル交換", odometer: 12_000, interval: ServiceInterval(distance: 3_000, months: 6))

        // act
        let next = NextService.all(after: [oil])

        // assert
        #expect(next == [
            NextService(id: Record.ID(kind: .maintenance, value: oil.id), last: oil.date, subject: .maintenance(title: "オイル交換"), date: date(2026, 7, 31), odometer: 15_000),
        ])
    }

    @Test func 期間だけの目安でも次の時期を出す() {
        // arrange
        let insurance = Maintenance(date: date(2026, 4, 1), title: "自賠責保険", interval: ServiceInterval(months: 12))

        // act
        let next = NextService.all(after: [insurance])

        // assert
        #expect(next.map(\.date) == [date(2027, 4, 1)])
    }

    @Test func 同じタイトルの新しい記録に置き換わる() {
        // arrange
        let maintenances = [
            Maintenance(date: date(2026, 6, 1), title: "オイル交換", odometer: 14_000, interval: ServiceInterval(distance: 3_000)),
            Maintenance(date: date(2026, 1, 1), title: "おいる交換 ", odometer: 12_000, interval: ServiceInterval(distance: 3_000)),
        ]

        // act
        let next = NextService.all(after: maintenances)

        // assert
        #expect(next.map(\.odometer) == [17_000])
    }

    @Test func 新しい記録に目安がなければ表示しない() {
        // arrange
        let maintenances = [
            Maintenance(date: date(2026, 1, 1), title: "オイル交換", odometer: 12_000, interval: ServiceInterval(distance: 3_000)),
            Maintenance(date: date(2026, 6, 1), title: "オイル交換", odometer: 14_000),
        ]

        // act
        let next = NextService.all(after: maintenances)

        // assert
        #expect(next.isEmpty)
    }

    // MARK: 時期が来たか

    @Test(arguments: [(9, 23, false), (10, 0, true)]) func 日付は当日から時期が来たとみなす(_ day: Int, _ hour: Int, _ expected: Bool) {
        // arrange
        let next = NextService(id: Record.ID(kind: .inspection, value: UUID()), last: date(2026, 1, 1), subject: .inspection(.oneYear), date: date(2027, 4, 10, hour: 18), odometer: nil)

        // act
        let isDue = next.isDue(on: date(2027, 4, day, hour: hour), odometer: nil)

        // assert
        #expect(isDue == expected)
    }

    @Test(arguments: [(14_999, false), (15_000, true), (nil, false)]) func 距離は達したら時期が来たとみなす(_ current: Int?, _ expected: Bool) {
        // arrange
        let next = NextService(id: Record.ID(kind: .maintenance, value: UUID()), last: date(2026, 1, 1), subject: .maintenance(title: "オイル交換"), date: date(2027, 1, 1), odometer: 15_000)

        // act
        let isDue = next.isDue(on: date(2026, 6, 1), odometer: current)

        // assert
        #expect(isDue == expected)
    }
}
