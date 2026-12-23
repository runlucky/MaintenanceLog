import Foundation

nonisolated struct Refueling: Identifiable, Hashable, Sendable {
    var id = UUID()
    var date: Date
    var odometer: Int
    var liters: Double
    var fuelType: FuelType? = nil
    var amount: Int? = nil
    var station = ""
    var coordinate: Coordinate? = nil
}

nonisolated enum FuelType: String, CaseIterable, Sendable { case premium, regular, diesel }

nonisolated struct Coordinate: Hashable, Sendable {
    var latitude: Double
    var longitude: Double
}
