import Foundation

/// 開いている入力画面
enum RecordForm: Identifiable {
    case refueling(RefuelingFormViewState)
    case maintenance(MaintenanceFormViewState)
    case inspection(InspectionFormViewState)

    init(_ dependencies: Dependencies, adding kind: RecordKind, to vehicleID: Vehicle.ID) {
        self = switch kind {
        case .refueling: .refueling(RefuelingFormViewState(dependencies, of: vehicleID))
        case .maintenance: .maintenance(MaintenanceFormViewState(dependencies, of: vehicleID))
        case .inspection: .inspection(InspectionFormViewState(dependencies, of: vehicleID))
        }
    }

    var id: ObjectIdentifier {
        switch self {
        case .refueling(let state): state.id
        case .maintenance(let state): state.id
        case .inspection(let state): state.id
        }
    }
}
