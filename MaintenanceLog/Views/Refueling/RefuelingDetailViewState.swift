import Foundation
import Observation

@Observable final class RefuelingDetailViewState {
    var form: RefuelingFormViewState? = nil
    private var deleted: Refueling? = nil
    private let id: Refueling.ID
    private let vehicleID: Vehicle.ID
    private let dependencies: Dependencies

    init(_ dependencies: Dependencies, id: Refueling.ID, of vehicleID: Vehicle.ID) {
        self.dependencies = dependencies
        self.id = id
        self.vehicleID = vehicleID
    }

    /// 消したあとも、画面が閉じるまでは内容を出しておく
    var refueling: Refueling? { deleted ?? dependencies.store.refueling(id) }

    var kilometersPerLiter: Double? {
        FuelEconomy(dependencies.store.refuelings(of: vehicleID)).kilometersPerLiter(of: id)
    }

    var conflict: OdometerConflict? {
        refueling.flatMap { OdometerConflict(.refueling($0), among: dependencies.store.records(of: vehicleID)) }
    }

    func edit() {
        form = refueling.map { RefuelingFormViewState(dependencies, editing: $0, of: vehicleID) }
    }

    func delete() throws {
        let refueling = refueling
        try dependencies.store.delete(Record.ID(kind: .refueling, value: id))
        deleted = refueling
    }
}
