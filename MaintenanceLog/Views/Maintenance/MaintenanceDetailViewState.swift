import Foundation
import Observation

@Observable final class MaintenanceDetailViewState {
    var form: MaintenanceFormViewState? = nil
    private var deleted: Maintenance? = nil
    private let id: Maintenance.ID
    private let vehicleID: Vehicle.ID
    private let dependencies: Dependencies

    init(_ dependencies: Dependencies, id: Maintenance.ID, of vehicleID: Vehicle.ID) {
        self.dependencies = dependencies
        self.id = id
        self.vehicleID = vehicleID
    }

    /// 消したあとも、画面が閉じるまでは内容を出しておく
    var maintenance: Maintenance? { deleted ?? dependencies.store.maintenance(id) }

    var conflict: OdometerConflict? {
        maintenance.flatMap { OdometerConflict(.maintenance($0), among: dependencies.store.records(of: vehicleID)) }
    }

    func data(of photo: Attachment) -> Data? { dependencies.store.data(of: photo) }

    func edit() {
        form = maintenance.map { MaintenanceFormViewState(dependencies, editing: $0, of: vehicleID) }
    }

    func delete() throws {
        let maintenance = maintenance
        try dependencies.store.delete(Record.ID(kind: .maintenance, value: id))
        deleted = maintenance
    }
}
