import Foundation

/// 記録の詳細画面
enum RecordDetail {
    case refueling(RefuelingFormViewState)
    case maintenance(MaintenanceFormViewState)
    case inspection(InspectionDetailViewState)

    init(_ dependencies: Dependencies, _ id: Record.ID, of vehicleID: Vehicle.ID) {
        self = switch id.kind {
        case .refueling: .refueling(RefuelingFormViewState(dependencies, editing: id.value, of: vehicleID))
        case .maintenance: .maintenance(MaintenanceFormViewState(dependencies, editing: id.value, of: vehicleID))
        case .inspection: .inspection(InspectionDetailViewState(dependencies, id: id.value, of: vehicleID))
        }
    }
}
