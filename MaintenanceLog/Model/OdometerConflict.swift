import Foundation

/// 日付の並びと食い違う走行距離
nonisolated struct OdometerConflict: Hashable, Sendable {
    /// 食い違う相手の記録
    let date: Date
    let odometer: Int
    /// 相手の記録のほうが古い
    let isEarlier: Bool

    /// 日付がすぐ前の記録より小さいか、すぐ後の記録より大きいときに作られる
    init?(_ record: Record, among records: [Record]) {
        guard let odometer = record.odometer else { return nil }
        let date = record.date
        let others = records.filter { $0.id != record.id && !$0.isUnordered(with: record) }
            .compactMap { other in other.odometer.map { (date: other.date, odometer: $0) } }
            .sorted { ($0.date, $0.odometer) < ($1.date, $1.odometer) }
        if let previous = others.last(where: { $0.date < date }), odometer < previous.odometer {
            self.init(date: previous.date, odometer: previous.odometer, isEarlier: true)
        } else if let next = others.first(where: { date < $0.date }), next.odometer < odometer {
            self.init(date: next.date, odometer: next.odometer, isEarlier: false)
        } else {
            return nil
        }
    }

    private init(date: Date, odometer: Int, isEarlier: Bool) {
        self.date = date
        self.odometer = odometer
        self.isEarlier = isEarlier
    }
}

private extension Record {
    /// 前後が決められない。法定点検は日付しか入力しないので、同じ日の記録とは比べられない
    nonisolated func isUnordered(with other: Record) -> Bool {
        date == other.date || [id.kind, other.id.kind].contains(.inspection) && Calendar.current.isDate(date, inSameDayAs: other.date)
    }
}
