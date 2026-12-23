import Foundation
import Observation

@Observable final class InspectionDetailViewState {
    var form: InspectionFormViewState? = nil
    let report = PreviewViewState()
    private var deleted: Inspection? = nil
    private let id: Inspection.ID
    private let vehicleID: Vehicle.ID
    private let dependencies: Dependencies

    init(_ dependencies: Dependencies, id: Inspection.ID, of vehicleID: Vehicle.ID) {
        self.dependencies = dependencies
        self.id = id
        self.vehicleID = vehicleID
    }

    /// 消したあとも、画面が閉じるまでは内容を出しておく
    var inspection: Inspection? { deleted ?? dependencies.store.inspection(id) }

    /// 装置ごとにまとめた項目
    var devices: [InspectionGroup] { inspection?.items.grouped(by: \.device) ?? [] }

    var conflict: OdometerConflict? {
        inspection.flatMap { OdometerConflict(.inspection($0), among: dependencies.store.records(of: vehicleID)) }
    }

    func data(of attachment: Attachment) -> Data? { dependencies.store.data(of: attachment) }

    func edit() {
        form = inspection.map { InspectionFormViewState(dependencies, editing: $0, of: vehicleID) }
    }

    func delete() throws {
        let inspection = inspection
        try dependencies.store.delete(Record.ID(kind: .inspection, value: id))
        deleted = inspection
    }
}
