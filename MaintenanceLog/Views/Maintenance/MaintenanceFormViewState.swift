import Foundation
import Observation

@Observable final class MaintenanceFormViewState: FormViewState {
    var draft: Maintenance {
        didSet { if oldValue.title != draft.title { fillInterval() } }
    }
    let photoLoader = AttachmentLoaderViewState()

    let isNew: Bool
    let today: Date
    private var original: Maintenance
    private let vehicleID: Vehicle.ID
    private let store: RecordStore

    init(_ dependencies: Dependencies, of vehicleID: Vehicle.ID) {
        store = dependencies.store
        self.vehicleID = vehicleID
        isNew = true
        today = dependencies.now()
        let draft = Maintenance(date: today.day)
        self.draft = draft
        original = draft
    }

    init(_ dependencies: Dependencies, editing maintenance: Maintenance, of vehicleID: Vehicle.ID) {
        store = dependencies.store
        self.vehicleID = vehicleID
        isNew = false
        today = dependencies.now()
        original = maintenance
        draft = maintenance
    }

    var vehicleName: String { store.vehicle(vehicleID)?.name ?? "" }

    var isEdited: Bool { draft != original }

    /// 距離の目安は、走行距離がないと次の時期を決められない
    var needsOdometer: Bool { draft.interval.distance != nil }

    var lacksOdometer: Bool { needsOdometer && draft.odometer == nil }

    var canSave: Bool {
        !maintenance.title.isEmpty && !photoLoader.loading && !lacksOdometer
            && [draft.odometer, draft.amount, draft.interval.distance, draft.interval.months].allSatisfy { ($0 ?? 0).isStorable }
            && draft.interval.distance != 0 && draft.interval.months != 0
    }

    var conflict: OdometerConflict? { OdometerConflict(.maintenance(draft), among: store.records(of: vehicleID)) }

    func save() throws { try store.save(maintenance, of: vehicleID, replacing: original) }

    func data(of photo: Attachment) -> Data? { store.data(of: photo) }

    private var maintenance: Maintenance {
        var maintenance = draft
        maintenance.title = draft.title.trimmed
        maintenance.memo = draft.memo.trimmed
        return maintenance
    }

    // MARK: 過去の記録

    /// 過去に使ったタイトルのうち、入力中の文字を含むもの。最近使った順
    var suggestions: [String] {
        let title = draft.title.comparable
        var used: Set<String> = [title]
        return store.maintenances(of: vehicleID).map(\.title).filter { past in
            used.insert(past.comparable).inserted && (title.isEmpty || past.comparable.contains(title))
        }
    }

    /// 次回の目安は、同じタイトルの前回の記録と同じにする。自分で変えた目安は書き換えない
    private func fillInterval() {
        guard isNew, draft.interval == original.interval else { return }
        let title = draft.title.comparable
        original.interval = store.maintenances(of: vehicleID).first { $0.title.comparable == title }?.interval ?? ServiceInterval()
        draft.interval = original.interval
    }
}
