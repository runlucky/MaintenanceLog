import Foundation

/// 次の法定点検や定期交換の時期。日付と走行距離のどちらかに達したら、その時期が来たとみなす
nonisolated struct NextService: Identifiable, Hashable, Sendable {
    enum Subject: Hashable, Sendable {
        case inspection(InspectionKind)
        case maintenance(title: String)
    }

    /// 前回の記録
    let id: Record.ID
    let last: Date
    let subject: Subject
    let date: Date?
    let odometer: Int?

    func isDue(on today: Date, odometer current: Int?) -> Bool {
        if let date, Calendar.gregorian.startOfDay(for: date) <= today { return true }
        if let odometer, let current, odometer <= current { return true }
        return false
    }
}

extension NextService {
    /// 完了した最新の点検の1年後
    nonisolated init?(after inspections: [Inspection], on today: Date) {
        guard let last = inspections.lastCompleted else { return nil }
        self.init(
            id: Record.ID(kind: .inspection, value: last.id), last: last.date, subject: .inspection(inspections.nextKind(on: today)),
            date: Calendar.gregorian.date(byAdding: .year, value: 1, to: last.date), odometer: nil
        )
    }

    /// 同じタイトルの最新の整備に、次回の目安があるもの
    nonisolated static func all(after maintenances: [Maintenance]) -> [NextService] {
        Dictionary(grouping: maintenances, by: \.title.comparable).values
            .compactMap { $0.max { $0.date < $1.date } }
            .filter { $0.interval != ServiceInterval() }
            .map { last in
                NextService(
                    id: Record.ID(kind: .maintenance, value: last.id), last: last.date, subject: .maintenance(title: last.title),
                    date: last.interval.months.flatMap { Calendar.gregorian.date(byAdding: .month, value: $0, to: last.date) },
                    odometer: last.interval.distance.flatMap { distance in last.odometer.map { $0 + distance } }
                )
            }
    }
}

nonisolated extension [Inspection] {
    var lastCompleted: Inspection? { filter(\.isCompleted).max { $0.date < $1.date } }

    /// 1年点検と2年点検を交互にする。1年点検を1回飛ばすと、次は2年点検の時期になる
    func nextKind(on today: Date) -> InspectionKind {
        guard let last = lastCompleted else { return .oneYear }
        let skipped = Calendar.gregorian.date(byAdding: .month, value: 18, to: last.date).map { $0 <= today } ?? false
        return skipped ? .twoYear : last.kind.next
    }
}
