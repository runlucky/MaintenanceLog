import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct InspectionFormViewStateTests {
    private let dependencies: Dependencies
    private let bike = Vehicle(name: "CB150R", frameNumber: "KC40-1000000", plateNumber: "多摩 さ 12-34")
    private let shop = Performer(isOwner: false, name: "見本モータース", address: "東京都見本区1-2-3")
    private let completed = Inspection(kind: .oneYear, date: day(-10), odometer: 11_000, isCompleted: true)
    private var store: RecordStore { dependencies.store }

    init() throws {
        dependencies = try .test()
        try store.save(bike)
    }

    private func newForm() -> InspectionFormViewState { InspectionFormViewState(dependencies, of: bike.id) }

    /// 完了した点検を開いた入力画面
    private func completedForm() throws -> InspectionFormViewState {
        try store.save(completed, of: bike.id)
        return InspectionFormViewState(dependencies, editing: completed, of: bike.id)
    }

    /// 途中まで入力したあと、ほかの端末で完了にされた入力画面
    private func formCompletedElsewhere() throws -> InspectionFormViewState {
        let form = newForm()
        form.inspection.odometer = 12_000
        form.saveProgress()
        let other = InspectionFormViewState(dependencies, editing: form.inspection, of: bike.id)
        fill(other)
        try other.save()
        return form
    }

    /// 完了にできるところまで入力する
    private func fill(_ form: InspectionFormViewState) {
        form.inspection.odometer = 12_000
        form.inspection.inspector.name = "見本 太郎"
        for item in form.inspection.items { form.inspection.results[item.id] = .good }
    }

    /// 店でパッドを交換したことにして、完了にできるところまで入力する
    private func fillService(_ form: InspectionFormViewState) {
        fill(form)
        form.inspection.results["brake.pad.wear"] = .serviced([.replaced])
        form.inspection.summary = "パッドを交換"
        form.mechanicIsOwner = false
        form.inspection.mechanic = shop
    }

    // MARK: 新しい点検

    @Test func 最初は乗り物の番号と前回の実施者と該当なしを引き継ぐ() throws {
        // arrange
        try store.save(Inspection(
            kind: .oneYear, date: day(-370), results: ["gas.pipe.leak": .notApplicable, "brake.pad.wear": .good],
            inspector: Performer(name: "見本 太郎"), isCompleted: true
        ), of: bike.id)

        // act
        let inspection = newForm().inspection

        // assert
        #expect(inspection.kind == .twoYear)
        #expect(inspection.date == day(0))
        #expect(inspection.frameNumber == bike.frameNumber)
        #expect(inspection.plateNumber == bike.plateNumber)
        #expect(inspection.results == ["gas.pipe.leak": .notApplicable])
        #expect(inspection.inspector == Performer(name: "見本 太郎"))
        #expect(inspection.odometer == nil)
    }

    @Test func 乗り物に番号がなければ前回の点検から引き継ぐ() throws {
        // arrange
        var vehicle = bike
        vehicle.frameNumber = ""
        try store.save(vehicle)
        try store.save(Inspection(kind: .oneYear, date: day(-370), frameNumber: "KC40-2000000", plateNumber: "見本 12-34"), of: bike.id)

        // act
        let inspection = newForm().inspection

        // assert
        #expect(inspection.frameNumber == "KC40-2000000")
        #expect(inspection.plateNumber == bike.plateNumber)
    }

    @Test func 何も変えずに閉じたら保存しない() {
        // arrange
        let form = newForm()

        // act
        form.saveProgress()

        // assert
        #expect(store.inspections(of: bike.id).isEmpty)
    }

    // MARK: 途中の保存

    @Test func 変えてすぐにはまだ保存しない() {
        // arrange
        let form = newForm()

        // act
        form.inspection.odometer = 12_000

        // assert
        #expect(!form.isEdited)
        #expect(store.inspections(of: bike.id).isEmpty)
    }

    @Test func 変えた内容を途中のまま自動で保存する() async throws {
        // arrange
        let form = newForm()

        // act
        form.inspection.odometer = 12_000
        form.inspection.results["brake.pad.wear"] = .good
        for _ in 0..<100 where store.inspections(of: bike.id).isEmpty { try await Task.sleep(for: .milliseconds(50)) }

        // assert
        #expect(store.inspections(of: bike.id) == [form.inspection])
        #expect(form.inspection.filledCount == 1)
        #expect(!form.inspection.isCompleted)
    }

    @Test func ほかの端末で入れた結果を消さない() throws {
        // arrange
        let form = newForm()
        form.inspection.odometer = 12_000
        form.saveProgress()
        var other = form.inspection
        other.results["brake.pad.wear"] = .good
        try store.save(other, of: bike.id)
        form.inspection.results["brake.disc.wear"] = .good

        // act
        form.saveProgress()

        // assert
        #expect(store.inspection(form.inspection.id)?.results == ["brake.pad.wear": .good, "brake.disc.wear": .good])
    }

    @Test func 途中で足した添付を保存する() {
        // arrange
        let form = newForm()
        let photo = Attachment(kind: .photo, fileName: "a.heic", newData: Data([1]))
        form.inspection.attachments = [photo]

        // act
        form.saveProgress()

        // assert
        #expect(form.inspection.attachments == [photo.stored])
        #expect(store.data(of: photo.stored) == Data([1]))
    }

    @Test func 途中で外した添付は消える() {
        // arrange
        let form = newForm()
        let photo = Attachment(kind: .photo, fileName: "a.heic", newData: Data([1]))
        form.inspection.attachments = [photo]
        form.saveProgress()
        form.inspection.attachments = []

        // act
        form.saveProgress()

        // assert
        #expect(form.inspection.attachments.isEmpty)
        #expect(store.data(of: photo.stored) == nil)
    }

    @Test func ほかの端末で消されたら保存できない() throws {
        // arrange
        let form = newForm()
        fill(form)
        form.saveProgress()

        // act
        try store.delete(Record.ID(kind: .inspection, value: form.inspection.id))

        // assert
        #expect(form.isDeleted)
        #expect(!form.canSave)
    }

    @Test func ほかの端末で消されたら作り直さない() throws {
        // arrange
        let form = newForm()
        form.inspection.odometer = 12_000
        form.saveProgress()
        try store.delete(Record.ID(kind: .inspection, value: form.inspection.id))
        form.inspection.odometer = 13_000

        // act
        form.saveProgress()

        // assert
        #expect(store.inspections(of: bike.id).isEmpty)
    }

    // MARK: 完了

    @Test func 何も入れていなければ完了にできない() {
        // act
        let form = newForm()

        // assert
        #expect(!form.canSave)
    }

    @Test func そろったら完了にできる() {
        // arrange
        let form = newForm()

        // act
        fill(form)

        // assert
        #expect(form.canSave)
    }

    @Test func 完了にすると名前の前後の空白を除く() throws {
        // arrange
        let form = newForm()
        fill(form)
        form.inspection.inspector.name = " 見本 太郎 "

        // act
        try form.save()

        // assert
        let saved = try #require(store.inspections(of: bike.id).first)
        #expect(saved.isCompleted)
        #expect(saved.inspector.name == "見本 太郎")
        #expect(saved.servicedOn == nil)
    }

    @Test func 空白だけの名前では完了にできない() {
        // arrange
        let form = newForm()
        fill(form)

        // act
        form.inspection.inspector.name = " "

        // assert
        #expect(form.problems == [.inspector])
    }

    @Test func 整備した人と概要もそろったら完了にできる() {
        // arrange
        let form = newForm()

        // act
        fillService(form)

        // assert
        #expect(form.canSave)
        #expect(form.inspection.serviceDate == day(0))
    }

    @Test func 整備をやめたら整備した人と完了日を残さない() throws {
        // arrange
        let form = newForm()
        fillService(form)
        form.inspection.results["brake.pad.wear"] = .good

        // act
        try form.save()

        // assert
        #expect(form.inspection.serviceDate == nil)
        #expect(store.inspections(of: bike.id).first?.mechanic == nil)
    }

    // MARK: 整備を完了した日

    @Test(arguments: [(0, -30), (-3, -1)]) func 整備を完了した日は選ぶまで点検日と一緒に動く(_ before: Int, _ after: Int) {
        // arrange
        let form = newForm()
        form.inspection.results["brake.pad.wear"] = .serviced([.replaced])
        form.inspection.date = day(before)

        // act
        form.inspection.date = day(after)

        // assert
        #expect(form.servicedOn == day(after))
    }

    @Test func 整備を完了した日を点検日と別に選べる() {
        // arrange
        let form = newForm()
        form.inspection.results["brake.pad.wear"] = .serviced([.replaced])
        form.inspection.date = day(-1)

        // act
        form.servicedOn = day(0)

        // assert
        #expect(form.inspection.serviceDate == day(0))
    }

    @Test func 整備を完了した日は点検日より前にならない() {
        // arrange
        let form = newForm()
        form.inspection.results["brake.pad.wear"] = .serviced([.replaced])
        form.inspection.date = day(-30)
        form.servicedOn = day(-20)

        // act
        form.inspection.date = day(-10)

        // assert
        #expect(form.servicedOn == day(-10))
    }

    @Test func 点検日を戻すと選んだ完了日も戻る() {
        // arrange
        let form = newForm()
        form.inspection.results["brake.pad.wear"] = .serviced([.replaced])
        form.inspection.date = day(-30)
        form.servicedOn = day(-20)
        form.inspection.date = day(-10)

        // act
        form.inspection.date = day(-30)

        // assert
        #expect(form.servicedOn == day(-20))
    }

    @Test func 整備の結果を外すと完了日がなくなる() {
        // arrange
        let form = newForm()
        form.inspection.results["brake.pad.wear"] = .serviced([.repaired])
        form.servicedOn = day(0)
        let item = form.item("brake.pad.wear")

        // act
        item[.repaired] = false

        // assert
        #expect(form.inspection.serviceDate == nil)
    }

    @Test func 結果を選び直しても選んだ完了日が残る() throws {
        // arrange
        let form = newForm()
        fill(form)
        form.inspection.date = day(-30)
        form.inspection.results["brake.pad.wear"] = .serviced([.repaired])
        form.inspection.summary = "パッド"
        form.servicedOn = day(-20)
        try form.save()
        let editing = InspectionFormViewState(dependencies, editing: try #require(store.inspection(form.inspection.id)), of: bike.id)
        let item = editing.item("brake.pad.wear")
        item[.repaired] = false
        item[.replaced] = true

        // act
        try editing.save()

        // assert
        #expect(store.inspection(form.inspection.id)?.serviceDate == day(-20))
    }

    // MARK: 走行距離の食い違い

    @Test(arguments: [(0, nil), (1, 12_010)] as [(Int, Int?)]) func 同じ日の給油とは走行距離を比べない(_ number: Int, _ expected: Int?) throws {
        // arrange
        try store.save(Refueling(date: day(0), odometer: 12_010, liters: 5), of: bike.id)
        let form = newForm()
        form.inspection.odometer = 12_000

        // act
        form.inspection.date = day(number)

        // assert
        #expect(form.conflict?.odometer == expected)
    }

    @Test func 給油も同じ日の点検とは走行距離を比べない() throws {
        // arrange
        let refueling = Refueling(date: day(0), odometer: 12_010, liters: 5)
        try store.save(refueling, of: bike.id)
        try store.save(Inspection(kind: .oneYear, date: day(0), odometer: 12_000), of: bike.id)

        // act
        let state = RefuelingFormViewState(dependencies, editing: refueling.id, of: bike.id)

        // assert
        #expect(state.conflict == nil)
    }

    // MARK: ほかの端末での完了

    @Test func ほかの端末で完了にされても何も変えなければ知らせない() throws {
        // act
        let form = try formCompletedElsewhere()

        // assert
        #expect(!form.isCompletedElsewhere)
    }

    @Test func ほかの端末で完了にされたら自動では書き換えない() throws {
        // arrange
        let form = try formCompletedElsewhere()
        let saved = try #require(store.inspection(form.inspection.id))
        form.inspection.results["brake.pad.wear"] = nil

        // act
        form.saveProgress()

        // assert
        #expect(form.isCompletedElsewhere && !form.failed)
        #expect(store.inspection(saved.id) == saved)
    }

    @Test func ほかの端末で完了にされても保存を押せば書き換える() throws {
        // arrange
        let form = try formCompletedElsewhere()
        form.inspection.results["brake.pad.wear"] = nil
        form.saveProgress()
        form.inspection.results["brake.pad.wear"] = .notApplicable

        // act
        try form.save()

        // assert
        let saved = try #require(store.inspection(form.inspection.id))
        #expect(saved.results["brake.pad.wear"] == .notApplicable)
        #expect(saved.isCompleted)
    }

    @Test func 保存前の変更がほかの端末での完了を取り消さない() throws {
        // arrange
        let form = newForm()
        form.inspection.odometer = 12_000
        form.saveProgress()
        form.inspection.odometer = 12_001
        var other = try #require(store.inspection(form.inspection.id))
        other.isCompleted = true
        other.attachments = [Attachment(kind: .pdf, fileName: "記録簿.pdf", newData: Data([1]))]
        try store.save(other, of: bike.id, replacing: store.inspection(other.id))

        // act
        form.saveProgress()

        // assert
        let saved = try #require(store.inspection(other.id))
        #expect(saved.isCompleted)
        #expect(saved.attachments.count == 1)
    }

    // MARK: 完了した点検の編集

    @Test func 完了した点検は開いただけでは変更なしとみなす() throws {
        // act
        let form = try completedForm()

        // assert
        #expect(!form.isEdited)
    }

    @Test func 完了した点検は自動では書き換えない() throws {
        // arrange
        let form = try completedForm()
        fill(form)

        // act
        form.saveProgress()

        // assert
        #expect(form.isEdited)
        #expect(store.inspection(completed.id) == completed)
    }

    @Test func 完了した点検は走行距離を消すと保存できない() throws {
        // arrange
        let form = try completedForm()
        fill(form)

        // act
        form.inspection.odometer = nil

        // assert
        #expect(!form.canSave)
    }

    @Test func 完了した点検は保存を押すと書き換わる() throws {
        // arrange
        let form = try completedForm()
        fill(form)
        form.inspection.odometer = 11_500

        // act
        try form.save()

        // assert
        let saved = try #require(store.inspection(completed.id))
        #expect(saved.odometer == 11_500)
        #expect(saved.isCompleted)
    }

    // MARK: 実施者

    @Test func 本人以外に切り替えると前回の店を入れる() throws {
        // arrange
        try store.save(Inspection(kind: .oneYear, date: day(-370), inspector: shop, isCompleted: true), of: bike.id)
        let form = newForm()
        form.inspection.inspector.name = "見本 太郎"

        // act
        form.inspectorIsOwner = false

        // assert
        #expect(form.inspection.inspector == shop)
    }

    @Test func 本人に戻すと入力した名前も戻る() {
        // arrange
        let form = newForm()
        form.inspection.inspector.name = "見本 太郎"
        form.inspectorIsOwner = false

        // act
        form.inspectorIsOwner = true

        // assert
        #expect(form.inspection.inspector == Performer(name: "見本 太郎"))
    }

    @Test func もう一度本人以外にすると入力した店の名前も戻る() {
        // arrange
        let form = newForm()
        form.inspectorIsOwner = false
        form.inspection.inspector.name = "別の店"
        form.inspectorIsOwner = true

        // act
        form.inspectorIsOwner = false

        // assert
        #expect(form.inspection.inspector.name == "別の店")
    }

    @Test func 最初は整備した人を点検した人と同じにする() {
        // act
        let form = newForm()

        // assert
        #expect(form.mechanicIsOwner == nil)
    }

    @Test func 整備した人を点検した人と別にできる() {
        // arrange
        let form = newForm()

        // act
        form.mechanicIsOwner = false

        // assert
        #expect(form.inspection.mechanic == Performer(isOwner: false))
    }

    @Test func 整備した人を点検した人と同じに戻せる() {
        // arrange
        let form = newForm()
        form.mechanicIsOwner = false

        // act
        form.mechanicIsOwner = nil

        // assert
        #expect(form.inspection.mechanic == nil)
    }
}
