import Foundation
import Observation

/// 法定点検の入力。途中の点検は自動で保存し、完了した点検は「保存」を押すまで書き換えない
@Observable final class InspectionFormViewState: FormViewState {
    enum Route: Hashable { case items, item(InspectionItem.ID) }

    var path: [Route] = []
    var failed = false
    let attachmentLoader = AttachmentLoaderViewState()

    /// 完了した点検を開いている
    let isCompleted: Bool
    let today: Date
    /// 新しい点検の初期値か、開いたときの値
    private let original: Inspection
    /// まだ保存していない変更と、変更を始めたときに保存されていた値
    private var edited: (base: Inspection?, new: Inspection)? = nil
    private var isSaved: Bool
    @ObservationIgnored private var saving: Task<Void, Never>? = nil
    /// 本人かどうかを切り替えたときに、入力した名前を戻すためのもの
    @ObservationIgnored private var typedPerformers: [Bool: Performer] = [:]
    private let vehicleID: Vehicle.ID
    private let store: RecordStore

    init(_ dependencies: Dependencies, of vehicleID: Vehicle.ID) {
        store = dependencies.store
        self.vehicleID = vehicleID
        isCompleted = false
        isSaved = false
        today = dependencies.now()
        let vehicle = dependencies.store.vehicle(vehicleID)
        let history = dependencies.store.inspections(of: vehicleID)
        original = Inspection(
            kind: history.nextKind(on: today), date: today.day,
            frameNumber: vehicle.map(\.frameNumber).flatMap { $0.isEmpty ? nil : $0 } ?? history.first?.frameNumber ?? "",
            plateNumber: vehicle.map(\.plateNumber).flatMap { $0.isEmpty ? nil : $0 } ?? history.first?.plateNumber ?? "",
            results: history.notApplicable, inspector: history.lastInspector(isOwner: true)
        )
    }

    init(_ dependencies: Dependencies, editing inspection: Inspection, of vehicleID: Vehicle.ID) {
        store = dependencies.store
        self.vehicleID = vehicleID
        isCompleted = inspection.isCompleted
        isSaved = true
        today = dependencies.now()
        original = inspection
    }

    var vehicleName: String { store.vehicle(vehicleID)?.name ?? "" }

    // MARK: 入力中の点検

    private var stored: Inspection? { store.inspection(original.id) }

    private var base: Inspection? { if let edited { edited.base } else { stored } }

    var inspection: Inspection {
        get { edited?.new ?? stored ?? original }
        set {
            guard newValue != inspection, !isDeleted else { return }
            edited = (base, newValue)
            if !isCompleted { saveLater() }
        }
    }

    var servicedOn: Date {
        get { inspection.serviceDate ?? inspection.date }
        set { inspection.servicedOn = newValue }
    }

    var inspectorIsOwner: Bool {
        get { inspection.inspector.isOwner }
        set { if newValue != inspectorIsOwner { inspection.inspector = performer(isOwner: newValue, replacing: inspection.inspector) } }
    }

    /// nilなら、点検した人と同じ
    var mechanicIsOwner: Bool? {
        get { inspection.mechanic?.isOwner }
        set { if newValue != mechanicIsOwner { inspection.mechanic = newValue.map { performer(isOwner: $0, replacing: inspection.mechanic) } } }
    }

    private func performer(isOwner: Bool, replacing old: Performer?) -> Performer {
        if let old { typedPerformers[old.isOwner] = old }
        return typedPerformers[isOwner] ?? store.inspections(of: vehicleID).lastInspector(isOwner: isOwner)
    }

    func data(of attachment: Attachment) -> Data? { store.data(of: attachment) }

    // MARK: 項目

    /// 装置ごとにまとめた項目
    var devices: [InspectionGroup] { inspection.items.grouped(by: \.device) }

    /// 入力を続ける項目
    var nextItem: InspectionItem? { inspection.nextItem(after: nil) }

    var omissionRule: OmissionRule { OmissionRule(inspection, history: store.inspections(of: vehicleID)) }

    func item(_ id: InspectionItem.ID) -> InspectionItemViewState { InspectionItemViewState(self, id) }

    // MARK: 保存

    /// 完了にするのに足りないもの
    var problems: [InspectionProblem] { completed.problems(history: store.inspections(of: vehicleID)) }

    var isEdited: Bool { if isCompleted, let edited { edited.new != edited.base } else { false } }

    var canSave: Bool { !isDeleted && !attachmentLoader.loading && problems.isEmpty && (inspection.amount ?? 0).isStorable }

    var conflict: OdometerConflict? { OdometerConflict(.inspection(inspection), among: store.records(of: vehicleID)) }

    /// ほかの端末で消された
    var isDeleted: Bool { isSaved && stored == nil }

    /// 途中の点検を開いているあいだに、ほかの端末で完了にされた。ここで直した内容は、自動では保存しない
    var isCompletedElsewhere: Bool { !isCompleted && edited != nil && stored?.isCompleted == true }

    /// 完了した点検として保存する
    func save() throws {
        try store.save(completed, of: vehicleID, replacing: base)
        edited = nil
    }

    private var completed: Inspection {
        var inspection = inspection
        inspection.isCompleted = true
        inspection.frameNumber = inspection.frameNumber.trimmed
        inspection.plateNumber = inspection.plateNumber.trimmed
        inspection.inspector = inspection.inspector.trimmed
        inspection.mechanic = inspection.servicedItems.isEmpty ? nil : inspection.mechanic?.trimmed
        inspection.servicedOn = inspection.servicedItems.isEmpty ? nil : inspection.servicedOn
        inspection.summary = inspection.summary.trimmed
        return inspection
    }

    /// 文字を打つたびに保存すると、iCloudへの送信が多くなりすぎる
    private func saveLater() {
        saving?.cancel()
        saving = Task {
            guard (try? await Task.sleep(for: .seconds(1))) != nil else { return }
            saveProgress()
        }
    }

    /// 途中の点検の、まだ保存していない変更を保存する
    func saveProgress() {
        guard !isCompleted, !isDeleted, !isCompletedElsewhere, let edited else { return }
        do {
            try store.save(edited.new, of: vehicleID, replacing: edited.base)
            self.edited = nil
            isSaved = true
        } catch {
            failed = true
        }
    }
}
