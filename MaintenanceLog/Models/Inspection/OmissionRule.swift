import Foundation

/// 点検項目を省略できるかの判断
nonisolated struct OmissionRule: Sendable {
    /// 新しい順
    private let earlier: [Inspection]

    /// `history`は同じ乗り物の点検。途中のものも含める
    init(_ inspection: Inspection, history: [Inspection]) {
        earlier = history.filter { $0.id != inspection.id && $0.date < inspection.date }.sorted { $1.date < $0.date }
    }

    /// 前回この項目に結果を入れた点検
    func previous(_ item: InspectionItem) -> Inspection? { earlier.first { $0.results[item.id] != nil } }

    /// 走行距離を理由にした省略は、2回続けてできない
    func allows(_ item: InspectionItem) -> Bool {
        item.omissions.contains(.sparkPlug) || item.omissions.contains(.distance) && previous(item)?.results[item.id] != .omitted
    }

    /// 前回から`inspection`までに走った距離を、1年あたりに直したもの
    func yearlyDistance(_ item: InspectionItem, to inspection: Inspection) -> Double? {
        guard let previous = previous(item), let start = previous.odometer, let end = inspection.odometer else { return nil }
        return (Double(end) - Double(start)) * 365 * 86_400 / inspection.date.timeIntervalSince(previous.date)
    }
}
