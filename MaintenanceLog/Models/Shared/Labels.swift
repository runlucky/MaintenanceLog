import Foundation

extension VehicleKind {
    var title: LocalizedStringResource {
        switch self {
        case .motorcycle: "バイク(126cc以上)"
        case .moped: "原付(125cc以下)"
        case .bicycle: "自転車"
        case .car: "車"
        }
    }

    var systemImage: String {
        switch self {
        case .motorcycle: "motorcycle"
        case .moped: "moped"
        case .bicycle: "bicycle"
        case .car: "car"
        }
    }
}

extension RecordKind {
    var title: LocalizedStringResource {
        switch self {
        case .refueling: "給油"
        case .maintenance: "整備"
        case .inspection: "法定点検"
        }
    }

    var systemImage: String {
        switch self {
        case .refueling: "fuelpump.nozzle.and.drop"
        case .maintenance: "wrench.and.screwdriver"
        case .inspection: "checklist"
        }
    }
}

extension FuelType {
    var title: LocalizedStringResource {
        switch self {
        case .premium: "ハイオク"
        case .regular: "レギュラー"
        case .diesel: "軽油"
        }
    }
}

extension FuelEconomy.Trend {
    var title: LocalizedStringResource {
        switch self {
        case .average: "移動平均"
        case .median: "移動中央値"
        }
    }
}

extension InspectionKind {
    var title: LocalizedStringResource {
        switch self {
        case .oneYear: "1年点検"
        case .twoYear: "2年点検"
        }
    }
}

extension OdometerConflict {
    var message: LocalizedStringResource {
        let day = date.formatted(.dateTime.year().month().day())
        return isEarlier ? "\(day)の記録(\(odometer) km)より小さい値です。" : "\(day)の記録(\(odometer) km)より大きい値です。"
    }
}

extension InspectionResult {
    var title: String {
        switch self {
        case .good: String(localized: "異状なし")
        case .serviced(let actions): ServiceAction.allCases.filter(actions.contains).map { String(localized: $0.title) }.formatted()
        case .notApplicable: String(localized: "該当なし")
        case .omitted: String(localized: "省略")
        }
    }

    /// 記録簿に書く記号。記号の決まっていないものは、言葉で書く
    var symbol: String {
        switch self {
        case .good: "レ"
        case .serviced(let actions): ServiceAction.allCases.filter(actions.contains).map(\.symbol).joined()
        case .notApplicable: "該当なし"
        case .omitted: "省略"
        }
    }
}

extension ServiceAction {
    var title: LocalizedStringResource {
        switch self {
        case .replaced: "交換"
        case .repaired: "修理"
        case .adjusted: "調整"
        case .tightened: "締付"
        case .cleaned: "清掃"
        case .lubricated: LocalizedStringResource("点検結果の給油", defaultValue: "給油")
        }
    }

    var symbol: String {
        switch self {
        case .replaced: "×"
        case .repaired: "△"
        case .adjusted: "A"
        case .tightened: "T"
        case .cleaned: "C"
        case .lubricated: "L"
        }
    }
}
