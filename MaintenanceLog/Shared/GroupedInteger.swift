import Foundation

/// 桁区切りの付いた整数。末尾の文字を消して「145,0」になっても、1450と読む
nonisolated struct GroupedInteger: ParseableFormatStyle {
    struct Strategy: ParseStrategy {
        func parse(_ value: String) throws -> Int {
            try Int(value.replacing(Locale.current.groupingSeparator ?? ",", with: ""), format: .number)
        }
    }

    var parseStrategy: Strategy { Strategy() }

    func format(_ value: Int) -> String { value.formatted() }
}
