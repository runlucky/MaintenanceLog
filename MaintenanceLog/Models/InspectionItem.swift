import Foundation

/// 法定点検の1項目
nonisolated struct InspectionItem: Identifiable, Hashable, Sendable {
    /// 省略できる条件
    enum Omission: Sendable {
        /// 前回の点検からの走行距離が短い
        case distance
        /// 白金プラグかイリジウムプラグが付いている
        case sparkPlug
    }

    /// 点検方法の1段落。`details`は、その下に続く箇条書き
    struct Method: Hashable, Sendable {
        let text: String
        let details: [String]

        init(_ text: String, details: [String] = []) {
            self.text = text
            self.details = details
        }
    }

    /// 保存に使うので、あとから変えない
    let id: String
    let device: String
    /// 装置によっては空
    let part: String
    let name: String
    /// 1年点検には含まれない
    let isTwoYearOnly: Bool
    let omissions: Set<Omission>
    let methods: [Method]

    /// 項目名だけでは何の点検か分からないので、いつも添える
    var heading: String { part.isEmpty ? device : part }

    /// CNG、LNG、圧縮水素で走る車だけの項目
    var isForGasFuel: Bool { id.hasPrefix("gas.") }
}

/// 同じ装置や箇所の項目をまとめたもの
nonisolated struct InspectionGroup: Identifiable, Hashable, Sendable {
    let name: String
    var items: [InspectionItem]
    var id: InspectionItem.ID? { items.first?.id }
}

nonisolated extension [InspectionItem] {
    /// 並び順のまま、続いている同じ名前の項目をまとめる
    func grouped(by name: KeyPath<InspectionItem, String>) -> [InspectionGroup] {
        reduce(into: []) { groups, item in
            if groups.last?.name == item[keyPath: name] {
                groups[groups.count - 1].items.append(item)
            } else {
                groups.append(InspectionGroup(name: item[keyPath: name], items: [item]))
            }
        }
    }
}
