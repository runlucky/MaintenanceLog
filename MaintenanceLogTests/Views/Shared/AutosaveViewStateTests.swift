import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct AutosaveViewStateTests {
    private let dependencies: Dependencies
    private let bike = Vehicle(name: "CB150R")
    private let oil = Maintenance(date: day(-10), title: "オイル交換", amount: 3_000)
    private let photo = MaintenanceLog.Attachment(kind: .photo, fileName: "a.heic", newData: Data([1]))
    private var store: RecordStore { dependencies.store }

    init() throws {
        dependencies = try .test()
        try dependencies.store.save(bike)
        try dependencies.store.save(oil, of: bike.id)
    }

    private func editing() -> AutosaveViewState<Maintenance, Maintenance> {
        MaintenanceFormViewState(dependencies, editing: oil.id, of: bike.id).autosave
    }

    private func adding() -> AutosaveViewState<Maintenance, Maintenance> {
        MaintenanceFormViewState(dependencies, of: bike.id).autosave
    }

    // MARK: 保存してある記録

    @Test func 変えてすぐにはまだ保存しない() {
        // arrange
        let autosave = editing()

        // act
        autosave.draft.memo = "10W-30"

        // assert
        #expect(store.maintenance(oil.id)?.memo == "")
    }

    @Test func 変えると何もしなくても保存する() async throws {
        // arrange
        let autosave = editing()

        // act
        autosave.draft.memo = "10W-30"
        // ほかのテストと並んで動くと、保存が1秒より遅れる
        for _ in 0..<100 where store.maintenance(oil.id)?.memo == "" { try await Task.sleep(for: .milliseconds(100)) }

        // assert
        #expect(store.maintenance(oil.id)?.memo == "10W-30")
    }

    @Test func 保存しても入力の途中の空白は消えない() {
        // arrange
        let autosave = editing()
        autosave.draft.memo = "10W-30 "

        // act
        autosave.save()

        // assert
        #expect(store.maintenance(oil.id)?.memo == "10W-30")
        #expect(autosave.draft.memo == "10W-30 ")
    }

    @Test func 保存したあとも続きを入力できる() {
        // arrange
        let autosave = editing()
        autosave.draft.memo = "10W-30 "
        autosave.save()
        autosave.draft.memo += "1.1L"

        // act
        autosave.save()

        // assert
        #expect(store.maintenance(oil.id)?.memo == "10W-30 1.1L")
    }

    @Test func 必須の項目が空のあいだは前の内容が残る() {
        // arrange
        let autosave = editing()
        autosave.draft.title = ""
        autosave.draft.amount = 4_000

        // act
        autosave.save()

        // assert
        #expect(autosave.value == nil)
        #expect(autosave.draft.title.isEmpty)
        #expect(store.maintenance(oil.id) == oil)
    }

    @Test func 必須の項目を入れ直すとほかの変更もまとめて保存する() {
        // arrange
        let autosave = editing()
        autosave.draft.title = ""
        autosave.draft.amount = 4_000
        autosave.save()
        autosave.draft.title = "オイルとフィルターの交換"

        // act
        autosave.save()

        // assert
        #expect(store.maintenance(oil.id)?.title == "オイルとフィルターの交換")
        #expect(store.maintenance(oil.id)?.amount == 4_000)
    }

    @Test func ほかの端末での変更が画面に出る() throws {
        // arrange
        let autosave = editing()
        var other = oil
        other.amount = 3_500

        // act
        try store.save(other, of: bike.id, replacing: oil)

        // assert
        #expect(autosave.draft.amount == 3_500)
    }

    @Test func 直しているあいだにほかの端末で変わった欄は残り画面にも出る() throws {
        // arrange
        let autosave = editing()
        autosave.draft.memo = "10W-30"
        var other = oil
        other.amount = 3_800
        try store.save(other, of: bike.id, replacing: oil)

        // act
        autosave.save()

        // assert
        #expect(store.maintenance(oil.id)?.memo == "10W-30")
        #expect(store.maintenance(oil.id)?.amount == 3_800)
        #expect(autosave.draft.amount == 3_800)
    }

    @Test func 足した写真は保存すると読み込んだものに替わる() {
        // arrange
        let autosave = editing()
        autosave.draft.photos.append(photo)

        // act
        autosave.save()

        // assert
        #expect(autosave.draft.photos == [photo.stored])
    }

    @Test func 写真を足したあとも続けて直せる() {
        // arrange
        let autosave = editing()
        autosave.draft.photos.append(photo)
        autosave.save()
        autosave.draft.memo = "10W-30"

        // act
        autosave.save()

        // assert
        #expect(store.maintenance(oil.id)?.photos == [photo.stored])
        #expect(store.data(of: photo.stored) == Data([1]))
    }

    @Test func 写真を外すと中身も消える() {
        // arrange
        let autosave = editing()
        autosave.draft.photos.append(photo)
        autosave.save()
        autosave.draft.photos = []

        // act
        autosave.save()

        // assert
        #expect(store.data(of: photo.stored) == nil)
    }

    // MARK: 削除

    @Test func ほかの端末で消されたことが分かる() throws {
        // arrange
        let autosave = editing()

        // act
        try store.delete(Record.ID(kind: .maintenance, value: oil.id))

        // assert
        #expect(autosave.isDeleted)
    }

    @Test func ほかの端末で消された記録は作り直さない() throws {
        // arrange
        let autosave = editing()
        autosave.draft.memo = "10W-30"
        try store.delete(Record.ID(kind: .maintenance, value: oil.id))

        // act
        autosave.save()

        // assert
        #expect(store.maintenance(oil.id) == nil)
        #expect(!autosave.failed)
    }

    @Test func 消したあとも画面が閉じるまでは内容を出す() throws {
        // arrange
        let state = MaintenanceFormViewState(dependencies, editing: oil.id, of: bike.id)
        state.draft.memo = "10W-30"

        // act
        try state.delete()

        // assert
        #expect(state.draft.memo == "10W-30")
        #expect(!state.autosave.isDeleted)
    }

    @Test func 消した記録は作り直さない() throws {
        // arrange
        let state = MaintenanceFormViewState(dependencies, editing: oil.id, of: bike.id)
        state.draft.memo = "10W-30"
        try state.delete()

        // act
        state.autosave.save()

        // assert
        #expect(store.maintenance(oil.id) == nil)
    }

    // MARK: 新しい記録

    @Test func 何も入れていない新しい記録は保存しない() {
        // arrange
        let autosave = adding()

        // act
        autosave.save()

        // assert
        #expect(!autosave.isEdited)
        #expect(store.maintenances(of: bike.id) == [oil])
    }

    @Test func 新しい記録は保存を頼まれるまで残さない() async throws {
        // arrange
        let autosave = adding()

        // act
        autosave.draft.title = "洗車"
        try await Task.sleep(for: .seconds(1.5))

        // assert
        #expect(autosave.isEdited)
        #expect(store.maintenances(of: bike.id) == [oil])
    }

    @Test func 新しい記録は保存したあとも同じ記録を直せる() {
        // arrange
        let autosave = adding()
        autosave.draft.title = "洗車"
        autosave.save()
        autosave.draft.amount = 500

        // act
        autosave.save()

        // assert
        #expect(store.maintenances(of: bike.id).map(\.title) == ["洗車", "オイル交換"])
        #expect(store.maintenances(of: bike.id).map(\.amount) == [500, 3_000])
    }

    @Test func 保存できなければ入力した内容を残して知らせる() throws {
        // arrange
        let autosave = adding()
        autosave.draft.title = "洗車"
        try store.deleteVehicle(bike.id)

        // act
        autosave.save()

        // assert
        #expect(autosave.failed)
        #expect(autosave.draft.title == "洗車")
    }
}
