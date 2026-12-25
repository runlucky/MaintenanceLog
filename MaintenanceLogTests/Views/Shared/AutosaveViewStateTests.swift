import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct AutosaveViewStateTests {
    private let dependencies: Dependencies
    private let bike = Vehicle(name: "CB150R")
    private let oil = Maintenance(date: day(-10), title: "オイル交換", amount: 3_000)
    private var store: RecordStore { dependencies.store }

    init() throws {
        dependencies = try .test()
        try dependencies.store.save(bike)
        try dependencies.store.save(oil, of: bike.id)
    }

    private func editing() -> AutosaveViewState<Maintenance, Maintenance> {
        MaintenanceFormViewState(dependencies, editing: oil.id, of: bike.id).autosave
    }

    // MARK: 保存してある記録

    @Test func 変えると何もしなくても保存する() async throws {
        let autosave = editing()
        autosave.draft.memo = "10W-30"
        #expect(store.maintenance(oil.id)?.memo == "")
        // ほかのテストと並んで動くと、保存が1秒より遅れる
        for _ in 0..<100 where store.maintenance(oil.id)?.memo == "" { try await Task.sleep(for: .milliseconds(100)) }
        #expect(store.maintenance(oil.id)?.memo == "10W-30")
    }

    @Test func 保存しても入力の途中の空白は消えない() {
        let autosave = editing()
        autosave.draft.memo = "10W-30 "
        autosave.save()
        #expect(store.maintenance(oil.id)?.memo == "10W-30")
        #expect(autosave.draft.memo == "10W-30 ")
        autosave.draft.memo += "1.1L"
        autosave.save()
        #expect(store.maintenance(oil.id)?.memo == "10W-30 1.1L")
    }

    @Test func 必須の項目が空のあいだは前の内容が残る() {
        let autosave = editing()
        autosave.draft.title = ""
        autosave.draft.amount = 4_000
        autosave.save()
        #expect(autosave.value == nil)
        #expect(autosave.draft.title.isEmpty)
        #expect(store.maintenance(oil.id) == oil)
        autosave.draft.title = "オイルとフィルターの交換"
        autosave.save()
        #expect(store.maintenance(oil.id)?.title == "オイルとフィルターの交換")
        #expect(store.maintenance(oil.id)?.amount == 4_000)
    }

    @Test func ほかの端末で変わった欄は残り画面にも出る() throws {
        let autosave = editing()
        var other = oil
        other.amount = 3_500
        try store.save(other, of: bike.id, replacing: oil)
        #expect(autosave.draft.amount == 3_500)

        autosave.draft.memo = "10W-30"
        let base = other
        other.amount = 3_800
        try store.save(other, of: bike.id, replacing: base)
        autosave.save()
        #expect(store.maintenance(oil.id)?.memo == "10W-30")
        #expect(store.maintenance(oil.id)?.amount == 3_800)
        #expect(autosave.draft.amount == 3_800)
    }

    @Test func 写真を足したあとも続けて直せる() throws {
        let photo = MaintenanceLog.Attachment(kind: .photo, fileName: "a.heic", newData: Data([1]))
        let autosave = editing()
        autosave.draft.photos.append(photo)
        autosave.save()
        #expect(autosave.draft.photos == [photo.stored])
        autosave.draft.memo = "10W-30"
        autosave.save()
        #expect(store.maintenance(oil.id)?.photos == [photo.stored])
        #expect(store.data(of: photo.stored) == Data([1]))
        autosave.draft.photos = []
        autosave.save()
        #expect(store.data(of: photo.stored) == nil)
    }

    // MARK: 削除

    @Test func ほかの端末で消された記録は作り直さない() throws {
        let autosave = editing()
        autosave.draft.memo = "10W-30"
        try store.delete(Record.ID(kind: .maintenance, value: oil.id))
        #expect(autosave.isDeleted)
        autosave.save()
        #expect(store.maintenance(oil.id) == nil)
        #expect(!autosave.failed)
    }

    @Test func 消したあとも画面が閉じるまでは内容を出し作り直さない() throws {
        let state = MaintenanceFormViewState(dependencies, editing: oil.id, of: bike.id)
        state.draft.memo = "10W-30"
        try state.delete()
        #expect(state.draft.memo == "10W-30")
        #expect(!state.autosave.isDeleted)
        state.autosave.save()
        #expect(store.maintenance(oil.id) == nil)
    }

    // MARK: 新しい記録

    @Test func 新しい記録は保存を頼まれるまで残さない() async throws {
        let autosave = MaintenanceFormViewState(dependencies, of: bike.id).autosave
        #expect(!autosave.isEdited)
        autosave.save()
        autosave.draft.title = "洗車"
        #expect(autosave.isEdited)
        try await Task.sleep(for: .seconds(1.5))
        #expect(store.maintenances(of: bike.id) == [oil])

        autosave.save()
        autosave.draft.amount = 500
        autosave.save()
        #expect(store.maintenances(of: bike.id).map(\.title) == ["洗車", "オイル交換"])
        #expect(store.maintenances(of: bike.id).map(\.amount) == [500, 3_000])
    }

    @Test func 保存できなければ入力した内容を残して知らせる() throws {
        let autosave = MaintenanceFormViewState(dependencies, of: bike.id).autosave
        autosave.draft.title = "洗車"
        try store.deleteVehicle(bike.id)
        autosave.save()
        #expect(autosave.failed)
        #expect(autosave.draft.title == "洗車")
    }
}
