import Foundation

/// 記録簿として完了するのに足りないもの
nonisolated enum InspectionProblem: Hashable, Sendable {
    case odometer
    case number
    case result(InspectionItem)
    /// 省略できない項目を省略している
    case omission(InspectionItem)
    case inspector
    case mechanic
    case summary
}

nonisolated extension Inspection {
    /// 空なら完了できる
    func problems(history: [Inspection]) -> [InspectionProblem] {
        let rule = OmissionRule(self, history: history)
        var problems: [InspectionProblem] = []
        if !(odometer ?? -1).isStorable { problems.append(.odometer) }
        if frameNumber.isEmpty && plateNumber.isEmpty { problems.append(.number) }
        problems += items.compactMap { item in
            switch results[item.id] {
            case nil: .result(item)
            case .omitted where !rule.allows(item): .omission(item)
            default: nil
            }
        }
        if !inspector.isFilled { problems.append(.inspector) }
        if !servicedItems.isEmpty {
            if mechanic?.isFilled == false { problems.append(.mechanic) }
            if summary.isEmpty { problems.append(.summary) }
        }
        return problems
    }

    /// `id`より後ろで最初の未入力の項目。なければ先頭から探す
    func nextItem(after id: InspectionItem.ID?) -> InspectionItem? {
        let start = items.firstIndex { $0.id == id }.map { $0 + 1 } ?? 0
        return (items[start...] + items[..<start]).first { results[$0.id] == nil }
    }
}

nonisolated extension [Inspection] {
    /// 付いていない装置は次も付いていないので、直近の結果が「該当なし」の項目を引き継ぐ
    var notApplicable: [InspectionItem.ID: InspectionResult] {
        let newest = sorted { $1.date < $0.date }
        return InspectionItem.all.reduce(into: [:]) { results, item in
            if newest.lazy.compactMap({ $0.results[item.id] }).first == .notApplicable { results[item.id] = .notApplicable }
        }
    }

    /// 前回点検した人。本人と、ほかの人や店を分けて探す
    func lastInspector(isOwner: Bool) -> Performer {
        sorted { $1.date < $0.date }.map(\.inspector).first { $0.isOwner == isOwner && !$0.name.isEmpty } ?? Performer(isOwner: isOwner)
    }
}
