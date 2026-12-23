import Foundation

nonisolated extension Calendar {
    /// 期間や年を数えるための西暦。端末の暦が和暦などでも変わらない
    static var gregorian: Calendar { Calendar(identifier: .gregorian) }
}
