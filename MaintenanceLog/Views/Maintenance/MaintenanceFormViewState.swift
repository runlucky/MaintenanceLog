import Foundation
import Observation

/// 整備の入力と詳細
@Observable final class MaintenanceFormViewState: Identifiable {
    let autosave: AutosaveViewState<Maintenance, Maintenance>
    let photoLoader = AttachmentLoaderViewState()

    let isNew: Bool
    let today: Date
    private let maintenanceID: Maintenance.ID
    private let vehicleID: Vehicle.ID
    private let store: RecordStore

    /// 新しい整備
    convenience init(_ dependencies: Dependencies, of vehicleID: Vehicle.ID) {
        self.init(dependencies, UUID(), isNew: true, of: vehicleID)
    }

    convenience init(_ dependencies: Dependencies, editing id: Maintenance.ID, of vehicleID: Vehicle.ID) {
        self.init(dependencies, id, isNew: false, of: vehicleID)
    }

    private init(_ dependencies: Dependencies, _ id: Maintenance.ID, isNew: Bool, of vehicleID: Vehicle.ID) {
        let store = dependencies.store
        self.store = store
        self.vehicleID = vehicleID
        self.isNew = isNew
        maintenanceID = id
        today = dependencies.now()
        autosave = AutosaveViewState(Maintenance(id: id, date: today.day), isNew: isNew, .init(
            stored: { store.maintenance(id) }, save: { try store.save($0, of: vehicleID, replacing: $1) },
            draft: { $0 }, value: { $0.storable }
        ))
    }

    var vehicleName: String { store.vehicle(vehicleID)?.name ?? "" }

    var draft: Maintenance {
        get { autosave.draft }
        set {
            let title = draft.title
            autosave.draft = newValue
            if title != newValue.title { fillInterval() }
        }
    }

    /// 距離の目安は、走行距離がないと次の時期を決められない
    var needsOdometer: Bool { draft.interval.distance != nil }

    var lacksOdometer: Bool { needsOdometer && draft.odometer == nil }

    var conflict: OdometerConflict? { OdometerConflict(.maintenance(draft), among: store.records(of: vehicleID)) }

    func data(of photo: Attachment) -> Data? { store.data(of: photo) }

    func delete() throws {
        try autosave.remove { try store.delete(Record.ID(kind: .maintenance, value: maintenanceID)) }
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

    /// 次回の目安は、同じタイトルの前回の記録と同じにする
    private func fillInterval() {
        guard isNew else { return }
        let title = draft.title.comparable
        autosave.prefill(\.interval, store.maintenances(of: vehicleID).first { $0.title.comparable == title }?.interval ?? ServiceInterval())
    }
}

private extension Maintenance {
    /// 保存する形にしたもの。必須の項目が足りないか、正しくない値があればnil
    var storable: Maintenance? {
        var maintenance = self
        maintenance.date = date.day
        maintenance.title = title.trimmed
        maintenance.memo = memo.trimmed
        guard !maintenance.title.isEmpty, interval.distance == nil || odometer != nil,
              [odometer, amount, interval.distance, interval.months].allSatisfy({ ($0 ?? 0).isStorable }),
              interval.distance != 0, interval.months != 0 else { return nil }
        return maintenance
    }
}
