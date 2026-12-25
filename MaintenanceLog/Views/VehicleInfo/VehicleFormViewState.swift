import Foundation
import Observation

/// 乗り物の登録
@Observable final class VehicleFormViewState: FormViewState {
    struct Draft: Equatable {
        var name = ""
        var kind: VehicleKind? = nil
        var frameNumber = ""
        var plateNumber = ""
        var photo: Attachment? = nil
    }

    var draft = Draft()
    let photoLoader = AttachmentLoaderViewState()

    private let vehicleID = UUID()
    private let saved: (Vehicle.ID) -> Void
    private let store: RecordStore

    /// 登録できたら、`saved`を呼ぶ
    init(_ dependencies: Dependencies, saved: @escaping (Vehicle.ID) -> Void) {
        store = dependencies.store
        self.saved = saved
    }

    var isEdited: Bool { draft != Draft() }

    var canSave: Bool { vehicle != nil && !photoLoader.loading }

    private var vehicle: Vehicle? {
        draft.kind.flatMap { kind in
            Vehicle(
                id: vehicleID, name: draft.name, kind: kind, frameNumber: draft.frameNumber, plateNumber: draft.plateNumber, photo: draft.photo
            )
            .storable
        }
    }

    func save() throws {
        guard let vehicle else { return }
        try store.save(vehicle)
        try store.save(Spec.initial(for: vehicle.kind), of: vehicleID)
        saved(vehicleID)
    }
}

extension Vehicle {
    /// 保存する形にしたもの。名前が空ならnil
    var storable: Vehicle? {
        var vehicle = self
        vehicle.name = name.trimmed
        vehicle.frameNumber = frameNumber.trimmed
        vehicle.plateNumber = plateNumber.trimmed
        return vehicle.name.isEmpty ? nil : vehicle
    }
}

private extension Spec {
    static func initial(for kind: VehicleKind) -> [Spec] {
        let names = [String(localized: "空気圧(前)"), String(localized: "空気圧(後)")] + (kind == .bicycle ? [] : [String(localized: "オイルグレード")])
        return names.map { Spec(name: $0) }
    }
}
