import Foundation

nonisolated enum RecordKind: String, CaseIterable, Sendable { case refueling, maintenance, inspection }

nonisolated enum Record: Identifiable, Hashable, Sendable {
    case refueling(Refueling)
    case maintenance(Maintenance)
    case inspection(Inspection)

    struct ID: Hashable, Sendable {
        let kind: RecordKind
        let value: UUID
    }

    var id: ID {
        switch self {
        case .refueling(let record): ID(kind: .refueling, value: record.id)
        case .maintenance(let record): ID(kind: .maintenance, value: record.id)
        case .inspection(let record): ID(kind: .inspection, value: record.id)
        }
    }

    var date: Date {
        switch self {
        case .refueling(let record): record.date
        case .maintenance(let record): record.date
        case .inspection(let record): record.date
        }
    }

    var odometer: Int? {
        switch self {
        case .refueling(let record): record.odometer
        case .maintenance(let record): record.odometer
        case .inspection(let record): record.odometer
        }
    }

    var amount: Int? {
        switch self {
        case .refueling(let record): record.amount
        case .maintenance(let record): record.amount
        case .inspection(let record): record.amount
        }
    }
}
