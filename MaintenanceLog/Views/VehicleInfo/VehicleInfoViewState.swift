import Foundation
import Observation

@Observable final class VehicleInfoViewState {
    let settings: AutosaveViewState<Vehicle, Vehicle>
    /// 何も書いていない行は、画面にだけ残して保存しない
    let specs: AutosaveViewState<[Spec], [Spec]>
    let photoLoader = AttachmentLoaderViewState()
    private var today: Date
    private let vehicleID: Vehicle.ID
    private let dependencies: Dependencies
    private var store: RecordStore { dependencies.store }

    init(_ dependencies: Dependencies, of vehicleID: Vehicle.ID) {
        self.dependencies = dependencies
        self.vehicleID = vehicleID
        today = dependencies.now()
        let store = dependencies.store
        settings = AutosaveViewState(Vehicle(id: vehicleID, name: ""), isNew: false, .init(
            stored: { store.vehicle(vehicleID) }, save: { try store.save($0, replacing: $1) }, draft: { $0 }, value: { $0.storable }
        ))
        specs = AutosaveViewState([], isNew: false, .init(
            stored: { store.vehicle(vehicleID) == nil ? nil : store.specs(of: vehicleID) },
            save: { try store.save($0, of: vehicleID, replacing: $1 ?? []) }, draft: { $0 }, value: { $0.storable }
        ))
    }

    var vehicle: Vehicle? { store.vehicle(vehicleID) }

    func data(of photo: Attachment) -> Data? { store.data(of: photo) }

    // MARK: 次回の時期

    struct Service: Identifiable {
        let next: NextService
        let isDue: Bool
        var id: Record.ID { next.id }
    }

    /// 時期が来たものから先に、日付の近い順
    var services: [Service] {
        let odometer = odometer
        let inspection = vehicle?.kind.recordKinds.contains(.inspection) == true ? NextService(after: store.inspections(of: vehicleID), on: today) : nil
        return ([inspection].compactMap(\.self) + NextService.all(after: store.maintenances(of: vehicleID)))
            .map { Service(next: $0, isDue: $0.isDue(on: today, odometer: odometer)) }
            .sorted { ($0.isDue ? 0 : 1, $0.next.date ?? .distantFuture, $0.next.odometer ?? 0) < ($1.isDue ? 0 : 1, $1.next.date ?? .distantFuture, $1.next.odometer ?? 0) }
    }

    /// 開いたまま日が変わったら呼ぶ
    func updateToday() { today = dependencies.now() }

    /// いちばん新しい日の値。同じ日の中では、大きい値を使う
    var odometer: Int? { store.records(of: vehicleID).lazy.compactMap(\.odometer).first }

    // MARK: 削除

    /// 乗り物と一緒に消える記録
    struct Contents: Equatable {
        let records: Int
        /// 法律で保存が必要な記録簿がある
        let hasInspectionRecord: Bool
    }

    var contents: Contents {
        Contents(records: store.records(of: vehicleID).count, hasInspectionRecord: store.inspections(of: vehicleID).contains(where: \.isCompleted))
    }
}

private extension [Spec] {
    /// 保存する形にしたもの。項目名のない値があればnil
    var storable: [Spec]? {
        let specs = map { Spec(id: $0.id, name: $0.name.trimmed, value: $0.value.trimmed) }.filter { !$0.name.isEmpty || !$0.value.isEmpty }
        return specs.allSatisfy { !$0.name.isEmpty } ? specs : nil
    }
}
