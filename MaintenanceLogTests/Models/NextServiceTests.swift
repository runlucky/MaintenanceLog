import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct NextServiceTests {
    private func date(_ year: Int, _ month: Int, _ day: Int, hour: Int = 10) -> Date {
        DateComponents(calendar: .gregorian, year: year, month: month, day: day, hour: hour).date!
    }

    // MARK: 法定点検

    @Test func 完了した最新の点検の一年後で種類は交互になる() {
        let last = Inspection(kind: .twoYear, date: date(2026, 4, 10), isCompleted: true)
        let next = NextService(after: [
            Inspection(kind: .oneYear, date: date(2025, 4, 1), isCompleted: true), last, Inspection(kind: .oneYear, date: date(2026, 12, 1)),
        ], on: date(2026, 12, 23))

        #expect(next == NextService(id: Record.ID(kind: .inspection, value: last.id), last: last.date, subject: .inspection(.oneYear), date: date(2027, 4, 10), odometer: nil))
    }

    @Test func 完了した点検がなければ次回は出さない() {
        #expect(NextService(after: [Inspection(kind: .oneYear, date: date(2026, 4, 1))], on: date(2026, 12, 23)) == nil)
        #expect(NextService(after: [], on: date(2026, 12, 23)) == nil)
    }

    @Test func 二年点検のあとの一年点検を飛ばしたら二年点検にする() {
        let last = Inspection(kind: .twoYear, date: date(2026, 4, 10), isCompleted: true)
        #expect(NextService(after: [last], on: date(2027, 10, 9))?.subject == .inspection(.oneYear))
        #expect(NextService(after: [last], on: date(2027, 10, 10))?.subject == .inspection(.twoYear))
    }

    // MARK: 定期交換

    @Test func 目安の距離と期間を足す() {
        let oil = Maintenance(date: date(2026, 1, 31), title: "オイル交換", odometer: 12_000, interval: ServiceInterval(distance: 3_000, months: 6))
        #expect(NextService.all(after: [oil]) == [
            NextService(id: Record.ID(kind: .maintenance, value: oil.id), last: oil.date, subject: .maintenance(title: "オイル交換"), date: date(2026, 7, 31), odometer: 15_000),
        ])
    }

    @Test func 同じタイトルの新しい記録に置き換わる() {
        let next = NextService.all(after: [
            Maintenance(date: date(2026, 6, 1), title: "オイル交換", odometer: 14_000, interval: ServiceInterval(distance: 3_000)),
            Maintenance(date: date(2026, 1, 1), title: "おいる交換 ", odometer: 12_000, interval: ServiceInterval(distance: 3_000)),
        ])

        #expect(next.map(\.odometer) == [17_000])
    }

    @Test func 新しい記録に目安がなければ表示しない() {
        let next = NextService.all(after: [
            Maintenance(date: date(2026, 1, 1), title: "オイル交換", odometer: 12_000, interval: ServiceInterval(distance: 3_000)),
            Maintenance(date: date(2026, 6, 1), title: "オイル交換", odometer: 14_000),
        ])

        #expect(next.isEmpty)
    }

    // MARK: 時期が来たか

    @Test func 日付は当日から時期が来たとみなす() {
        let next = NextService(id: Record.ID(kind: .inspection, value: UUID()), last: date(2026, 1, 1), subject: .inspection(.oneYear), date: date(2027, 4, 10, hour: 18), odometer: nil)
        #expect(!next.isDue(on: date(2027, 4, 9, hour: 23), odometer: nil))
        #expect(next.isDue(on: date(2027, 4, 10, hour: 0), odometer: nil))
    }

    @Test(arguments: [(14_999, false), (15_000, true), (nil, false)]) func 距離は達したら時期が来たとみなす(_ current: Int?, _ expected: Bool) {
        let next = NextService(id: Record.ID(kind: .maintenance, value: UUID()), last: date(2026, 1, 1), subject: .maintenance(title: "オイル交換"), date: date(2027, 1, 1), odometer: 15_000)
        #expect(next.isDue(on: date(2026, 6, 1), odometer: current) == expected)
    }

    @Test func 次の法定点検はうるう日をはさんでも同じ月日になる() {
        let last = Inspection(kind: .oneYear, date: date(2027, 4, 10), isCompleted: true)
        #expect(NextService(after: [last], on: date(2027, 5, 1))?.date == date(2028, 4, 10))
    }

    @Test func 期間だけの目安でも次の時期を出す() {
        let next = NextService.all(after: [Maintenance(date: date(2026, 4, 1), title: "自賠責保険", interval: ServiceInterval(months: 12))])
        #expect(next.map(\.date) == [date(2027, 4, 1)])
    }
}
