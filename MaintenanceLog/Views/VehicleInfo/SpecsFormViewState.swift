import Foundation
import Observation

/// 覚え書きをまとめて直す
@Observable final class SpecsFormViewState: FormViewState {
    var draft: [Spec]

    private let original: [Spec]
    private let vehicleID: Vehicle.ID
    private let store: RecordStore

    init(_ dependencies: Dependencies, of vehicleID: Vehicle.ID) {
        store = dependencies.store
        self.vehicleID = vehicleID
        let specs = dependencies.store.specs(of: vehicleID)
        draft = specs
        original = specs
    }

    var vehicleName: String { store.vehicle(vehicleID)?.name ?? "" }

    var isEdited: Bool { specs != original }

    var canSave: Bool { specs.allSatisfy { !$0.name.isEmpty } }

    func add() { draft.append(Spec()) }

    func save() throws { try store.save(specs, of: vehicleID, replacing: original) }

    /// 何も書いていない行は捨てる
    private var specs: [Spec] {
        draft.map { spec in
            var spec = spec
            spec.name = spec.name.trimmed
            spec.value = spec.value.trimmed
            return spec
        }
        .filter { !$0.name.isEmpty || !$0.value.isEmpty }
    }
}
