import Foundation

/// 1月から12月までの1年ごとに払った額
nonisolated struct RunningCost: Hashable, Sendable {
    private let amounts: [Int: [RecordKind: Int]]

    init(_ records: [Record]) {
        amounts = records.reduce(into: [:]) { amounts, record in
            amounts[Calendar.gregorian.component(.year, from: record.date), default: [:]][record.id.kind, default: 0] += record.amount ?? 0
        }
    }

    /// 記録のある年
    var years: Set<Int> { Set(amounts.keys) }

    /// 記録のある種類
    var kinds: Set<RecordKind> { Set(amounts.values.flatMap(\.keys)) }

    func total(in year: Int) -> Int { amounts[year]?.values.reduce(0, +) ?? 0 }

    func amount(_ kind: RecordKind, in year: Int) -> Int { amounts[year]?[kind] ?? 0 }
}
