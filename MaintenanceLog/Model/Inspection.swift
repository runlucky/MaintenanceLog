import Foundation

nonisolated struct Inspection: Identifiable, Hashable, Sendable {
    var id = UUID()
    var kind: InspectionKind
    var date: Date
    var odometer: Int? = nil
    /// 点検したときの車台番号とナンバー。あとで乗り物の設定を変えても変わらない
    var frameNumber = ""
    var plateNumber = ""
    var results: [InspectionItem.ID: InspectionResult] = [:]
    var inspector = Performer()
    /// 点検と整備で実施者が違うときだけ入れる
    var mechanic: Performer? = nil
    var summary = ""
    /// 点検日と別に選んだ、整備を完了した日
    var servicedOn: Date? = nil
    var amount: Int? = nil
    var attachments: [Attachment] = []
    var isCompleted = false

    /// この種類で点検する項目
    var items: [InspectionItem] { InspectionItem.all.filter { kind == .twoYear || !$0.isTwoYearOnly } }

    /// 結果を入れた項目の数
    var filledCount: Int { items.count { results[$0.id] != nil } }

    var servicedItems: [InspectionItem] { items.filter { if case .serviced = results[$0.id] { true } else { false } } }

    /// 整備を完了した日。整備をしていなければnil
    var serviceDate: Date? { servicedItems.isEmpty ? nil : max(servicedOn ?? date, date) }
}

nonisolated enum InspectionKind: String, CaseIterable, Sendable {
    case oneYear, twoYear

    var next: Self {
        switch self {
        case .oneYear: .twoYear
        case .twoYear: .oneYear
        }
    }
}

nonisolated enum InspectionResult: Hashable, Sendable {
    case good
    case serviced(Set<ServiceAction>)
    case notApplicable
    case omitted
}

nonisolated enum ServiceAction: String, CaseIterable, Sendable {
    case replaced, repaired, adjusted, tightened, cleaned, lubricated
}

/// 点検や整備をした人
nonisolated struct Performer: Hashable, Sendable {
    /// 乗り物の使用者本人。本人でなければ、記録簿に住所も書く
    var isOwner = true
    var name = ""
    var address = ""

    var isFilled: Bool { !name.isEmpty && (isOwner || !address.isEmpty) }

    var trimmed: Performer { Performer(isOwner: isOwner, name: name.trimmed, address: address.trimmed) }
}
