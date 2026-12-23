import Foundation
import Observation

/// 点検項目を1つずつ進む画面
@Observable final class InspectionItemViewState {
    private(set) var item: InspectionItem
    /// 入力する項目が残っていない
    private(set) var isFinished = false
    private var visited: [InspectionItem] = []
    private let form: InspectionFormViewState

    init(_ form: InspectionFormViewState, _ id: InspectionItem.ID) {
        self.form = form
        item = InspectionItem.all.first { $0.id == id } ?? InspectionItem.all[0]
    }

    var count: Int { form.inspection.items.count }

    /// 1から数えた番号
    var number: Int { (form.inspection.items.firstIndex(of: item) ?? 0) + 1 }

    // MARK: 結果

    var result: InspectionResult? { form.inspection.results[item.id] }

    /// まだ何も入れていなかった項目なら、選ぶと次へ進む
    subscript(result: InspectionResult) -> Bool {
        get { self.result == result }
        set {
            let wasEmpty = self.result == nil
            form.inspection.results[item.id] = newValue ? result : nil
            if wasEmpty { goForward() }
        }
    }

    /// 整備は1つの項目に複数選べるので、選んでも次へ進まない
    subscript(action: ServiceAction) -> Bool {
        get { actions.contains(action) }
        set {
            let actions = newValue ? actions.union([action]) : actions.subtracting([action])
            form.inspection.results[item.id] = actions.isEmpty ? nil : .serviced(actions)
        }
    }

    private var actions: Set<ServiceAction> { if case .serviced(let actions) = result { actions } else { [] } }

    // MARK: まとめて該当なし

    /// 同じ箇所の、この項目とまだ入力していない項目
    var group: [InspectionItem] {
        let inspection = form.inspection
        return inspection.items.filter {
            $0.device == item.device && $0.part == item.part && ($0 == item || inspection.results[$0.id] == nil)
        }
    }

    func markGroupNotApplicable() {
        for item in group { form.inspection.results[item.id] = .notApplicable }
        goForward()
    }

    // MARK: 省略

    var canOmit: Bool { form.omissionRule.allows(item) }

    /// 走行距離の条件を判断する材料
    struct Previous {
        let date: Date
        let odometer: Int?
        let wasOmitted: Bool
        let yearlyDistance: Double?
    }

    var previous: Previous? {
        let rule = form.omissionRule
        return rule.previous(item).map {
            Previous(
                date: $0.date, odometer: $0.odometer, wasOmitted: $0.results[item.id] == .omitted,
                yearlyDistance: rule.yearlyDistance(item, to: form.inspection)
            )
        }
    }

    // MARK: 移動

    /// 次の未入力の項目へ進む。残っていなければ終わる
    func goForward() {
        guard let next = form.inspection.nextItem(after: item.id), next != item else { return isFinished = true }
        visited.append(item)
        item = next
    }

    var canGoBack: Bool { !visited.isEmpty }

    /// 直前に見ていた項目に戻る
    func goBack() {
        guard let last = visited.popLast() else { return }
        item = last
    }
}
