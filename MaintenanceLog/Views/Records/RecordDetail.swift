import Foundation

/// 記録の詳細画面
enum RecordDetail {
    case refueling(RefuelingDetailViewState)
    case maintenance(MaintenanceDetailViewState)
    case inspection(InspectionDetailViewState)

    init(_ dependencies: Dependencies, _ id: Record.ID, of vehicleID: Vehicle.ID) {
        self = switch id.kind {
        case .refueling: .refueling(RefuelingDetailViewState(dependencies, id: id.value, of: vehicleID))
        case .maintenance: .maintenance(MaintenanceDetailViewState(dependencies, id: id.value, of: vehicleID))
        case .inspection: .inspection(InspectionDetailViewState(dependencies, id: id.value, of: vehicleID))
        }
    }
}
