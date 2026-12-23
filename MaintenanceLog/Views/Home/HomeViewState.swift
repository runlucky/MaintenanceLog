import Foundation
import Observation

@Observable final class HomeViewState {
    enum Route: Hashable { case record(Record.ID, of: Vehicle.ID), stats(Vehicle.ID), vehicleInfo(Vehicle.ID) }

    var path: [Route] = []
    var recordForm: RecordForm? = nil
    var vehicleForm: VehicleFormViewState? = nil
    private var selectedID: Vehicle.ID? {
        didSet { dependencies.defaults?.set(selectedID?.uuidString, forKey: "selectedVehicle") }
    }
    private var retries = 0
    private let dependencies: Dependencies

    init(_ dependencies: Dependencies) {
        self.dependencies = dependencies
        selectedID = dependencies.defaults?.string(forKey: "selectedVehicle").flatMap(UUID.init)
    }

    enum Content: Equatable { case registration, records(Vehicle), unreadable }

    /// 選んだ乗り物がなくなっていたら、最初に登録したものを出す
    var content: Content {
        // 読んでおくと、`retry()`で画面が読み直す
        _ = retries
        guard let vehicles = try? dependencies.store.vehicles else { return .unreadable }
        return (vehicles.first { $0.id == selectedID } ?? vehicles.first).map(Content.records) ?? .registration
    }

    func retry() { retries += 1 }

    // MARK: 乗り物

    var vehicles: [Vehicle] { (try? dependencies.store.vehicles) ?? [] }

    var vehicle: Vehicle? { if case .records(let vehicle) = content { vehicle } else { nil } }

    /// 別の乗り物に変えると、開いている画面を閉じて一覧に戻る
    var selection: Vehicle.ID? {
        get { vehicle?.id }
        set {
            selectedID = newValue
            path = []
        }
    }

    /// 登録すると、その乗り物に切り替わる
    func registration() -> VehicleFormViewState {
        VehicleFormViewState(dependencies) { [weak self] in
            self?.selectedID = $0
            // 入力しているあいだに乗り物がほかの端末で削除されると、その入力画面が残っている
            self?.recordForm = nil
        }
    }

    func addVehicle() { vehicleForm = registration() }

    func deleteVehicle(_ id: Vehicle.ID) throws {
        try dependencies.store.deleteVehicle(id)
        selection = nil
    }

    // MARK: 記録

    struct Row: Identifiable {
        let record: Record
        let kilometersPerLiter: Double?
        var id: Record.ID { record.id }
    }

    struct Month: Identifiable {
        /// 月の初日
        let id: Date
        let rows: [Row]
    }

    /// 月ごとの記録。新しい順
    var months: [Month] {
        guard let vehicle else { return [] }
        let records = dependencies.store.records(of: vehicle.id)
        let economy = FuelEconomy(records.compactMap { if case .refueling(let refueling) = $0 { refueling } else { nil } })
        return Dictionary(grouping: records) { Calendar.current.dateInterval(of: .month, for: $0.date)?.start ?? $0.date }
            .map { start, records in
                Month(id: start, rows: records.map { Row(record: $0, kilometersPerLiter: economy.kilometersPerLiter(of: $0.id.value)) })
            }
            .sorted { $1.id < $0.id }
    }

    func add(_ kind: RecordKind) {
        recordForm = vehicle.map { RecordForm(dependencies, adding: kind, to: $0.id) }
    }

    /// 途中の法定点検
    var unfinishedInspection: Inspection? {
        vehicle.flatMap { dependencies.store.inspections(of: $0.id).first { !$0.isCompleted } }
    }

    func resume(_ inspection: Inspection) {
        recordForm = vehicle.map { .inspection(InspectionFormViewState(dependencies, editing: inspection, of: $0.id)) }
    }

    // MARK: 子の画面

    func detail(of id: Record.ID, _ vehicleID: Vehicle.ID) -> RecordDetail { RecordDetail(dependencies, id, of: vehicleID) }

    func stats(of vehicleID: Vehicle.ID) -> StatsViewState { StatsViewState(dependencies, of: vehicleID) }

    func vehicleInfo(of vehicleID: Vehicle.ID) -> VehicleInfoViewState { VehicleInfoViewState(dependencies, of: vehicleID) }
}
