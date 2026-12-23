import Foundation
import Observation

/// 乗り物の登録と編集
@Observable final class VehicleFormViewState: FormViewState {
    struct Draft: Equatable {
        var name = ""
        var kind: VehicleKind? = nil
        var frameNumber = ""
        var plateNumber = ""
        var photo: Attachment? = nil
    }

    var draft: Draft
    let photoLoader = AttachmentLoaderViewState()

    private let editing: Vehicle?
    private let original: Draft
    private let vehicleID: Vehicle.ID
    private let saved: (Vehicle.ID) -> Void
    private let store: RecordStore

    /// 登録できたら、`saved`を呼ぶ
    init(_ dependencies: Dependencies, saved: @escaping (Vehicle.ID) -> Void) {
        store = dependencies.store
        self.saved = saved
        editing = nil
        vehicleID = UUID()
        original = Draft()
        draft = Draft()
    }

    init(_ dependencies: Dependencies, editing vehicle: Vehicle) {
        store = dependencies.store
        saved = { _ in }
        editing = vehicle
        vehicleID = vehicle.id
        let draft = Draft(
            name: vehicle.name, kind: vehicle.kind, frameNumber: vehicle.frameNumber, plateNumber: vehicle.plateNumber, photo: vehicle.photo
        )
        self.draft = draft
        original = draft
    }

    var isNew: Bool { editing == nil }

    var isEdited: Bool { draft != original }

    var canSave: Bool { vehicle != nil && !photoLoader.loading }

    private var vehicle: Vehicle? {
        let name = draft.name.trimmed
        guard !name.isEmpty, let kind = draft.kind else { return nil }
        return Vehicle(
            id: vehicleID, name: name, kind: kind, frameNumber: draft.frameNumber.trimmed,
            plateNumber: draft.plateNumber.trimmed, photo: draft.photo
        )
    }

    func save() throws {
        guard let vehicle else { return }
        try store.save(vehicle, replacing: editing)
        if isNew { try store.save(Spec.initial(for: vehicle.kind), of: vehicleID) }
        saved(vehicleID)
    }

    func data(of photo: Attachment) -> Data? { store.data(of: photo) }
}

private extension Spec {
    static func initial(for kind: VehicleKind) -> [Spec] {
        let names = [String(localized: "空気圧(前)"), String(localized: "空気圧(後)")] + (kind == .bicycle ? [] : [String(localized: "オイルグレード")])
        return names.map { Spec(name: $0) }
    }
}
