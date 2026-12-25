import Foundation

nonisolated struct Maintenance: Identifiable, Hashable, Sendable {
    var id = UUID()
    var date: Date
    var title = ""
    var odometer: Int? = nil
    var memo = ""
    var amount: Int? = nil
    var interval = ServiceInterval()
    var photos: [Attachment] = []
}

/// 次に同じ整備をするまでの目安
nonisolated struct ServiceInterval: Hashable, Sendable {
    var distance: Int? = nil
    var months: Int? = nil
}
