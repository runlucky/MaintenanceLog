import Foundation
import Observation

@Observable final class VehicleInfoViewState {
    var specsForm: SpecsFormViewState? = nil
    var vehicleForm: VehicleFormViewState? = nil
    private var today: Date
    private let vehicleID: Vehicle.ID
    private let dependencies: Dependencies
    private var store: RecordStore { dependencies.store }

    init(_ dependencies: Dependencies, of vehicleID: Vehicle.ID) {
        self.dependencies = dependencies
        self.vehicleID = vehicleID
        today = dependencies.now()
    }

    var vehicle: Vehicle? { store.vehicle(vehicleID) }

    var specs: [Spec] { store.specs(of: vehicleID) }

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

    /// いちばん新しい日の値。法定点検は日付しか入力しないので、同じ日の中では大きい値を使う
    var odometer: Int? {
        let records = store.records(of: vehicleID).filter { $0.odometer != nil }
        return records.prefix { Calendar.current.isDate($0.date, inSameDayAs: records[0].date) }.compactMap(\.odometer).max()
    }

    // MARK: 編集と削除

    func editSpecs() { specsForm = SpecsFormViewState(dependencies, of: vehicleID) }

    func editVehicle() { vehicleForm = vehicle.map { VehicleFormViewState(dependencies, editing: $0) } }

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
