import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct InspectionFormViewStateTests {
    private let dependencies: Dependencies
    private let bike = Vehicle(name: "CB150R", frameNumber: "KC40-1000000", plateNumber: "多摩 さ 12-34")
    private let shop = Performer(isOwner: false, name: "見本モータース", address: "東京都見本区1-2-3")
    private var store: RecordStore { dependencies.store }

    init() throws {
        dependencies = try .test()
        try store.save(bike)
    }

    private func newForm() -> InspectionFormViewState { InspectionFormViewState(dependencies, of: bike.id) }

    /// 完了にできるところまで入力する
    private func fill(_ form: InspectionFormViewState) {
        form.inspection.odometer = 12_000
        form.inspection.inspector.name = "見本 太郎"
        for item in form.inspection.items { form.inspection.results[item.id] = .good }
    }

    // MARK: 新しい点検

    @Test func 最初は乗り物の番号と前回の実施者と該当なしを引き継ぐ() throws {
        try store.save(Inspection(
            kind: .oneYear, date: day(-370), results: ["gas.pipe.leak": .notApplicable, "brake.pad.wear": .good],
            inspector: Performer(name: "見本 太郎"), isCompleted: true
        ), of: bike.id)
        let inspection = newForm().inspection
        #expect(inspection.kind == .twoYear)
        #expect(inspection.date == day(0))
        #expect(inspection.frameNumber == bike.frameNumber)
        #expect(inspection.plateNumber == bike.plateNumber)
        #expect(inspection.results == ["gas.pipe.leak": .notApplicable])
        #expect(inspection.inspector == Performer(name: "見本 太郎"))
        #expect(inspection.odometer == nil)
    }

    @Test func 乗り物に番号がなければ前回の点検から引き継ぐ() throws {
        var vehicle = bike
        vehicle.frameNumber = ""
        try store.save(vehicle)
        try store.save(Inspection(kind: .oneYear, date: day(-370), frameNumber: "KC40-2000000", plateNumber: "見本 12-34"), of: bike.id)
        #expect(newForm().inspection.frameNumber == "KC40-2000000")
        #expect(newForm().inspection.plateNumber == bike.plateNumber)
    }

    @Test func 何も変えずに閉じたら保存しない() {
        newForm().saveProgress()
        #expect(store.inspections(of: bike.id).isEmpty)
    }

    // MARK: 途中の保存

    @Test func 変えた内容を途中のまま自動で保存する() async throws {
        let form = newForm()
        form.inspection.odometer = 12_000
        form.inspection.results["brake.pad.wear"] = .good
        #expect(!form.isEdited)
        #expect(store.inspections(of: bike.id).isEmpty)

        for _ in 0..<100 where store.inspections(of: bike.id).isEmpty { try await Task.sleep(for: .milliseconds(50)) }
        #expect(store.inspections(of: bike.id) == [form.inspection])
        #expect(form.inspection.filledCount == 1)
        #expect(!form.inspection.isCompleted)
    }

    @Test func ほかの端末で入れた結果を消さない() throws {
        let form = newForm()
        form.inspection.odometer = 12_000
        form.saveProgress()

        var other = form.inspection
        other.results["brake.pad.wear"] = .good
        try store.save(other, of: bike.id)

        form.inspection.results["brake.disc.wear"] = .good
        form.saveProgress()
        #expect(store.inspection(form.inspection.id)?.results == ["brake.pad.wear": .good, "brake.disc.wear": .good])
    }

    @Test func 途中で外した添付は消える() throws {
        let form = newForm()
        let photo = Attachment(kind: .photo, fileName: "a.heic", newData: Data([1]))
        form.inspection.attachments = [photo]
        form.saveProgress()
        #expect(form.inspection.attachments == [photo.stored])
        form.inspection.attachments = []
        form.saveProgress()
        #expect(form.inspection.attachments.isEmpty)
        #expect(store.data(of: photo.stored) == nil)
    }

    @Test func ほかの端末で消されたら作り直さない() throws {
        let form = newForm()
        form.inspection.odometer = 12_000
        form.saveProgress()
        try store.delete(Record.ID(kind: .inspection, value: form.inspection.id))
        #expect(form.isDeleted)
        #expect(!form.canSave)
        form.inspection.odometer = 13_000
        form.saveProgress()
        #expect(store.inspections(of: bike.id).isEmpty)
    }

    // MARK: 完了

    @Test func そろったら完了にできる() throws {
        let form = newForm()
        #expect(!form.canSave)
        fill(form)
        form.inspection.inspector.name = " 見本 太郎 "
        #expect(form.canSave)
        try form.save()

        let saved = try #require(store.inspections(of: bike.id).first)
        #expect(saved.isCompleted)
        #expect(saved.inspector.name == "見本 太郎")
        #expect(saved.servicedOn == nil)
    }

    @Test func 空白だけの名前では完了にできない() {
        let form = newForm()
        fill(form)
        form.inspection.inspector.name = " "
        #expect(form.problems == [.inspector])
    }

    @Test func 整備をやめたら整備した人と完了日を残さない() throws {
        let form = newForm()
        fill(form)
        form.inspection.results["brake.pad.wear"] = .serviced([.replaced])
        form.inspection.summary = "パッドを交換"
        #expect(form.inspection.serviceDate == day(0))
        form.mechanicIsOwner = false
        form.inspection.mechanic = shop
        #expect(form.canSave)

        form.inspection.results["brake.pad.wear"] = .good
        #expect(form.inspection.serviceDate == nil)
        try form.save()
        #expect(store.inspections(of: bike.id).first?.mechanic == nil)
    }

    @Test func 整備を完了した日は点検日より前にならない() {
        let form = newForm()
        form.inspection.date = day(-3)
        form.inspection.results["brake.pad.wear"] = .serviced([.replaced])
        #expect(form.servicedOn == day(-3))
        form.inspection.date = day(-1)
        #expect(form.servicedOn == day(-1))
        form.servicedOn = day(0)
        #expect(form.inspection.serviceDate == day(0))
    }

    @Test func 整備を完了した日は選ぶまで点検日と一緒に動く() {
        let form = newForm()
        form.inspection.results["brake.pad.wear"] = .serviced([.replaced])
        form.inspection.date = day(-30)
        #expect(form.servicedOn == day(-30))
        form.servicedOn = day(-20)
        form.inspection.date = day(-10)
        #expect(form.servicedOn == day(-10))
        form.inspection.date = day(-30)
        #expect(form.servicedOn == day(-20))
    }

    @Test func 結果を選び直しても選んだ完了日が残る() throws {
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
        #expect(editing.inspection.serviceDate == nil)
        item[.replaced] = true
        try editing.save()
        #expect(store.inspection(form.inspection.id)?.serviceDate == day(-20))
    }

    @Test func 同じ日の給油とは走行距離を比べない() throws {
        let refueling = Refueling(date: day(0).addingTimeInterval(-3_600), odometer: 12_010, liters: 5)
        try store.save(refueling, of: bike.id)
        let form = newForm()
        form.inspection.odometer = 12_000
        #expect(form.conflict == nil)
        form.saveProgress()
        #expect(RefuelingDetailViewState(dependencies, id: refueling.id, of: bike.id).conflict == nil)
        form.inspection.date = day(1)
        #expect(form.conflict?.odometer == 12_010)
    }

    // MARK: ほかの端末での完了

    @Test func ほかの端末で完了にされたら自動では書き換えない() throws {
        let form = newForm()
        form.inspection.odometer = 12_000
        form.saveProgress()
        let other = InspectionFormViewState(dependencies, editing: form.inspection, of: bike.id)
        fill(other)
        try other.save()
        let saved = try #require(store.inspection(form.inspection.id))
        #expect(!form.isCompletedElsewhere)

        form.inspection.results["brake.pad.wear"] = nil
        form.saveProgress()
        #expect(form.isCompletedElsewhere && !form.failed)
        #expect(store.inspection(saved.id) == saved)

        form.inspection.results["brake.pad.wear"] = .notApplicable
        try form.save()
        #expect(store.inspection(saved.id)?.results["brake.pad.wear"] == .notApplicable)
        #expect(store.inspection(saved.id)?.isCompleted == true)
    }

    @Test func 保存前の変更がほかの端末での完了を取り消さない() throws {
        let form = newForm()
        form.inspection.odometer = 12_000
        form.saveProgress()
        form.inspection.odometer = 12_001
        var other = try #require(store.inspection(form.inspection.id))
        other.isCompleted = true
        other.attachments = [Attachment(kind: .pdf, fileName: "記録簿.pdf", newData: Data([1]))]
        try store.save(other, of: bike.id, replacing: store.inspection(other.id))
        form.saveProgress()
        #expect(store.inspection(other.id)?.isCompleted == true)
        #expect(store.inspection(other.id)?.attachments.count == 1)
    }

    // MARK: 完了した点検の編集

    @Test func 完了した点検は保存を押すまで書き換えない() throws {
        let inspection = Inspection(kind: .oneYear, date: day(-10), odometer: 11_000, isCompleted: true)
        try store.save(inspection, of: bike.id)
        let form = InspectionFormViewState(dependencies, editing: inspection, of: bike.id)
        #expect(!form.isEdited)
        fill(form)
        form.saveProgress()
        #expect(form.isEdited)
        #expect(store.inspection(inspection.id) == inspection)

        form.inspection.odometer = nil
        #expect(!form.canSave)
        form.inspection.odometer = 11_500
        try form.save()
        #expect(store.inspection(inspection.id)?.odometer == 11_500)
        #expect(store.inspection(inspection.id)?.isCompleted == true)
    }

    // MARK: 実施者

    @Test func 本人かどうかを切り替えて戻すと入力した名前も戻る() throws {
        try store.save(Inspection(kind: .oneYear, date: day(-370), inspector: shop, isCompleted: true), of: bike.id)
        let form = newForm()
        form.inspection.inspector.name = "見本 太郎"
        form.inspectorIsOwner = false
        #expect(form.inspection.inspector == shop)
        form.inspection.inspector.name = "別の店"
        form.inspectorIsOwner = true
        #expect(form.inspection.inspector == Performer(name: "見本 太郎"))
        form.inspectorIsOwner = false
        #expect(form.inspection.inspector.name == "別の店")
    }

    @Test func 整備した人は点検した人と同じか選べる() {
        let form = newForm()
        #expect(form.mechanicIsOwner == nil)
        form.mechanicIsOwner = false
        #expect(form.inspection.mechanic == Performer(isOwner: false))
        form.mechanicIsOwner = nil
        #expect(form.inspection.mechanic == nil)
    }
}
