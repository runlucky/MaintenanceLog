import Foundation

nonisolated extension Date {
    /// その日の始まり
    var day: Date { Calendar.current.startOfDay(for: self) }

    /// その日の正午
    var noon: Date { Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: self) ?? self }
}
