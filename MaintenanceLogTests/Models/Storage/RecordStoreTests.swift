import Foundation
import Observation
import Testing
@testable import MaintenanceLog

@Suite struct RecordStoreTests {
    private let store: RecordStore
    private let bike = Vehicle(name: "CB150R", kind: .motorcycle, frameNumber: "KC40-1000000", plateNumber: "多摩 さ 12-34")

    /// すべての項目を入れた給油
    private let refueling = Refueling(
        date: day(1), odometer: 12_345, liters: 8.53, fuelType: .premium, amount: 1_580,
        station: "ENEOS", coordinate: Coordinate(latitude: 35.78, longitude: 139.27)
    )

    /// 添付のほかの項目をすべて入れた点検
    private let inspection = Inspection(
        kind: .twoYear, date: day(1), odometer: 12_000, frameNumber: "KC40-1000000", plateNumber: "多摩 さ 12-34",
        results: ["brake.pad.wear": .serviced([.replaced, .cleaned]), "brake.disc.wear": .good, "gas.pipe.leak": .notApplicable, "wheel.tire.condition": .omitted],
        inspector: Performer(isOwner: false, name: "見本モータース", address: "東京都見本区1-2-3"),
        mechanic: Performer(name: "見本 太郎"),
        summary: "パッドを交換", servicedOn: day(2), amount: 12_000, isCompleted: true
    )
    private let report = Attachment(kind: .pdf, fileName: "記録簿.pdf", newData: Data([1]))

    init() throws {
        store = try .inMemory()
        try store.save(bike)
    }

    private func photo(_ fileName: String, _ byte: UInt8) -> MaintenanceLog.Attachment { Attachment(kind: .photo, fileName: fileName, newData: Data([byte])) }

    // MARK: 乗り物

    @Test func 乗り物は名前を変えても登録した順に並ぶ() throws {
        // arrange
        let bicycle = Vehicle(name: "自転車", kind: .bicycle)
        try store.save(bicycle)
        var renamed = bike
        renamed.name = "愛車"

        // act
        try store.save(renamed)

        // assert
        #expect(try store.vehicles == [renamed, bicycle])
        #expect(store.vehicle(bicycle.id) == bicycle)
    }

    @Test func 乗り物を消すと記録も添付もすべて消える() throws {
        // arrange
        let photos = [photo("a.jpg", 1), photo("b.jpg", 2)]
        let vehiclePhoto = photo("bike.jpg", 9)
        var withPhoto = bike
        withPhoto.photo = vehiclePhoto
        try store.save(withPhoto)
        try store.save(Refueling(date: day(1), odometer: 100, liters: 5), of: bike.id)
        try store.save(Maintenance(date: day(2), title: "オイル交換", photos: photos), of: bike.id)
        try store.save(Inspection(kind: .oneYear, date: day(3)), of: bike.id)
        try store.save([Spec(name: "空気圧(前)")], of: bike.id)

        // act
        try store.deleteVehicle(bike.id)

        // assert
        #expect(try store.vehicles.isEmpty)
        #expect(store.records(of: bike.id).isEmpty)
        #expect(store.specs(of: bike.id).isEmpty)
        #expect((photos + [vehiclePhoto]).allSatisfy { store.data(of: $0.stored) == nil })
    }

    @Test func 乗り物に写真を付けられる() throws {
        // arrange
        let photo = photo("a.jpg", 1)
        var vehicle = bike
        vehicle.photo = photo

        // act
        try store.save(vehicle)

        // assert
        #expect(store.vehicle(bike.id)?.photo == photo.stored)
        #expect(store.data(of: photo.stored) == Data([1]))
    }

    @Test func 乗り物の写真を差し替えると古い写真は消える() throws {
        // arrange
        let old = photo("old.jpg", 1)
        let new = photo("new.jpg", 2)
        var vehicle = bike
        vehicle.photo = old
        try store.save(vehicle)
        vehicle.photo = new

        // act
        try store.save(vehicle)

        // assert
        #expect(store.vehicle(bike.id)?.photo == new.stored)
        #expect(store.data(of: new.stored) == Data([2]))
        #expect(store.data(of: old.stored) == nil)
    }

    @Test func 乗り物の写真を外すと中身も消える() throws {
        // arrange
        let photo = photo("a.jpg", 1)
        var vehicle = bike
        vehicle.photo = photo
        try store.save(vehicle)
        vehicle.photo = nil

        // act
        try store.save(vehicle, replacing: store.vehicle(bike.id))

        // assert
        #expect(store.vehicle(bike.id)?.photo == nil)
        #expect(store.data(of: photo.stored) == nil)
    }

    @Test func 編集しているあいだにほかの端末で変わった乗り物の設定は残る() throws {
        // arrange
        var other = bike, draft = bike
        other.photo = photo("a.jpg", 1)
        other.frameNumber = "KC40-2000000"
        try store.save(other, replacing: bike)
        draft.name = "愛車"

        // act
        try store.save(draft, replacing: bike)

        // assert
        #expect(store.vehicle(bike.id) == Vehicle(
            id: bike.id, name: "愛車", kind: .motorcycle, frameNumber: "KC40-2000000", plateNumber: bike.plateNumber, photo: other.photo?.stored
        ))
    }

    @Test func 編集しているあいだに消された乗り物は作り直さない() throws {
        // arrange
        try store.deleteVehicle(bike.id)

        // act & assert
        #expect(throws: RecordStore.Failure.vehicleNotFound) { try store.save(bike, replacing: bike) }
        #expect(try store.vehicles.isEmpty)
    }

    // MARK: 記録の並び

    @Test func 記録は全種類をまとめて新しい順に並ぶ() throws {
        // arrange
        let refueling = Refueling(date: day(2), odometer: 100, liters: 5)
        let maintenance = Maintenance(date: day(3), title: "オイル交換")
        let inspection = Inspection(kind: .twoYear, date: day(1))
        try store.save(refueling, of: bike.id)
        try store.save(maintenance, of: bike.id)
        try store.save(inspection, of: bike.id)

        // act
        let records = store.records(of: bike.id)

        // assert
        #expect(records == [.maintenance(maintenance), .refueling(refueling), .inspection(inspection)])
    }

    @Test func 同じ日の記録は走行距離の大きい順に並ぶ() throws {
        // arrange
        try store.save(Refueling(date: day(2).addingTimeInterval(18 * 3_600), odometer: 100, liters: 5), of: bike.id)
        try store.save(Refueling(date: day(2).addingTimeInterval(9 * 3_600), odometer: 300, liters: 5), of: bike.id)
        try store.save(Maintenance(date: day(2), title: "オイル交換", odometer: 200), of: bike.id)

        // act
        let records = store.records(of: bike.id)
        let refuelings = store.refuelings(of: bike.id)

        // assert
        #expect(records.map(\.odometer) == [300, 200, 100])
        #expect(refuelings.map(\.odometer) == [300, 100])
    }

    @Test func ほかの乗り物の記録は混ざらない() throws {
        // arrange
        let bicycle = Vehicle(name: "自転車", kind: .bicycle)
        try store.save(bicycle)
        try store.save(Maintenance(date: day(1), title: "チェーン交換"), of: bicycle.id)
        try store.save(Maintenance(date: day(1), title: "オイル交換"), of: bike.id)

        // act
        let titles = [bike, bicycle].map { store.maintenances(of: $0.id).map(\.title) }

        // assert
        #expect(titles == [["オイル交換"], ["チェーン交換"]])
    }

    // MARK: 記録の読み書き

    @Test func 給油のすべての項目を読み書きできる() throws {
        // act
        try store.save(refueling, of: bike.id)

        // assert
        #expect(store.refueling(refueling.id) == refueling)
    }

    @Test func 給油の任意の項目を空に戻せる() throws {
        // arrange
        try store.save(refueling, of: bike.id)
        let cleared = Refueling(id: refueling.id, date: refueling.date, odometer: refueling.odometer, liters: refueling.liters)

        // act
        try store.save(cleared, of: bike.id)

        // assert
        #expect(store.refuelings(of: bike.id) == [cleared])
    }

    @Test func 整備のすべての項目を読み書きできる() throws {
        // arrange
        let photos = [photo("a.jpg", 1), photo("b.jpg", 2)]
        let maintenance = Maintenance(
            date: day(1), title: "オイル交換", odometer: 12_000, memo: "10W-30", amount: 3_000,
            interval: ServiceInterval(distance: 3_000, months: 6), photos: photos
        )

        // act
        try store.save(maintenance, of: bike.id)

        // assert
        var expected = maintenance
        expected.photos = photos.map(\.stored)
        #expect(store.maintenance(maintenance.id) == expected)
        #expect(expected.photos.map(store.data) == [Data([1]), Data([2])])
    }

    @Test func 整備の写真を入れ替えると外した写真は消える() throws {
        // arrange
        let photos = [photo("a.jpg", 1), photo("b.jpg", 2)]
        var original = Maintenance(date: day(1), title: "オイル交換", photos: photos)
        try store.save(original, of: bike.id)
        original.photos = photos.map(\.stored)
        let added = photo("c.jpg", 3)
        var draft = original
        draft.photos = [photos[1].stored, added]

        // act
        try store.save(draft, of: bike.id, replacing: original)

        // assert
        var expected = original
        expected.photos = [photos[1].stored, added.stored]
        #expect(store.maintenance(original.id) == expected)
        #expect(expected.photos.map(store.data) == [Data([2]), Data([3])])
        #expect(store.data(of: photos[0].stored) == nil)
    }

    @Test func 法定点検のすべての項目を読み書きできる() throws {
        // arrange
        var inspection = inspection
        inspection.attachments = [report]

        // act
        try store.save(inspection, of: bike.id)

        // assert
        inspection.attachments = [report.stored]
        #expect(store.inspection(inspection.id) == inspection)
        #expect(store.data(of: report.stored) == Data([1]))
    }

    @Test func 完了した法定点検を途中に戻して項目を空にできる() throws {
        // arrange
        var inspection = inspection
        inspection.attachments = [report]
        try store.save(inspection, of: bike.id)
        inspection.attachments = [report.stored]
        inspection.mechanic = nil
        inspection.results["brake.disc.wear"] = nil
        inspection.isCompleted = false

        // act
        try store.save(inspection, of: bike.id)

        // assert
        #expect(store.inspections(of: bike.id) == [inspection])
    }

    @Test func 記録を消すと添付も消える() throws {
        // arrange
        let photo = photo("a.jpg", 1)
        try store.save(Maintenance(date: day(1), title: "オイル交換", photos: [photo]), of: bike.id)
        try store.save(Refueling(date: day(1), odometer: 100, liters: 5), of: bike.id)
        try store.save(Inspection(kind: .oneYear, date: day(1)), of: bike.id)

        // act
        for record in store.records(of: bike.id) { try store.delete(record.id) }

        // assert
        #expect(store.records(of: bike.id).isEmpty)
        #expect(store.data(of: photo.stored) == nil)
    }

    @Test func 乗り物がなければ保存しない() throws {
        // act & assert
        #expect(throws: RecordStore.Failure.vehicleNotFound) {
            try store.save(Refueling(date: day(1), odometer: 100, liters: 5), of: UUID())
        }
        #expect(store.records(of: bike.id).isEmpty)
    }

    // MARK: ほかの端末での変更

    @Test func 編集しているあいだにほかの端末で足した写真は残り消した写真は戻らない() throws {
        // arrange
        let photos = [photo("a.jpg", 1), photo("b.jpg", 2), photo("c.jpg", 3)]
        var original = Maintenance(date: day(1), title: "オイル交換", photos: photos)
        try store.save(original, of: bike.id)
        original.photos = photos.map(\.stored)

        let added = photo("d.jpg", 4)
        var other = original
        other.photos = [photos[0].stored, photos[1].stored, added]
        try store.save(other, of: bike.id, replacing: original)

        var draft = original
        draft.memo = "フィルターも交換"
        draft.photos.removeFirst()

        // act
        try store.save(draft, of: bike.id, replacing: original)

        // assert
        let saved = try #require(store.maintenance(original.id))
        #expect(saved.memo == "フィルターも交換")
        #expect(Set(saved.photos) == [photos[1].stored, added.stored])
    }

    @Test func 編集しているあいだにほかの端末で変わった欄は残る() throws {
        // arrange
        let refueling = Refueling(date: day(1), odometer: 1_000, liters: 5)
        try store.save(refueling, of: bike.id)
        var other = refueling, draft = refueling
        other.amount = 1_500
        try store.save(other, of: bike.id, replacing: refueling)
        draft.station = "ENEOS"

        // act
        try store.save(draft, of: bike.id, replacing: refueling)

        // assert
        #expect(store.refueling(refueling.id) == Refueling(id: refueling.id, date: day(1), odometer: 1_000, liters: 5, amount: 1_500, station: "ENEOS"))
    }

    @Test func 編集しているあいだにほかの端末で入れた点検結果は残る() throws {
        // arrange
        let inspection = Inspection(kind: .oneYear, date: day(1), results: ["brake.pad.wear": .good])
        try store.save(inspection, of: bike.id)
        var other = inspection, draft = inspection
        other.results["wheel.tire.condition"] = .good
        other.summary = "タイヤの溝 3 mm"
        try store.save(other, of: bike.id, replacing: inspection)
        draft.results["brake.pad.wear"] = .serviced([.replaced])

        // act
        try store.save(draft, of: bike.id, replacing: inspection)

        // assert
        let saved = try #require(store.inspection(inspection.id))
        #expect(saved.results == ["brake.pad.wear": .serviced([.replaced]), "wheel.tire.condition": .good])
        #expect(saved.summary == "タイヤの溝 3 mm")
    }

    @Test func 編集しているあいだに消された記録はすべての欄を書いて戻す() throws {
        // arrange
        let refueling = Refueling(date: day(1), odometer: 1_000, liters: 5, amount: 900)
        try store.save(refueling, of: bike.id)
        try store.delete(Record.ID(kind: .refueling, value: refueling.id))
        var draft = refueling
        draft.station = "ENEOS"

        // act
        try store.save(draft, of: bike.id, replacing: refueling)

        // assert
        #expect(store.refueling(refueling.id) == draft)
    }

    // MARK: 覚え書き

    @Test func 覚え書きは渡した順に並ぶ() throws {
        // arrange
        let specs = [Spec(name: "空気圧(前)", value: "200"), Spec(name: "空気圧(後)", value: "225"), Spec(name: "オイルグレード")]

        // act
        try store.save(specs, of: bike.id)

        // assert
        #expect(store.specs(of: bike.id) == specs)
    }

    @Test func 覚え書きは並べ替えられ渡さなかったものは消える() throws {
        // arrange
        let front = Spec(name: "空気圧(前)", value: "200")
        var oil = Spec(name: "オイルグレード")
        try store.save([front, Spec(name: "空気圧(後)", value: "225"), oil], of: bike.id)
        oil.value = "10W-30"

        // act
        try store.save([oil, front], of: bike.id, replacing: store.specs(of: bike.id))

        // assert
        #expect(store.specs(of: bike.id) == [oil, front])
    }

    @Test func 編集しているあいだにほかの端末で足した覚え書きは残る() throws {
        // arrange
        let front = Spec(name: "空気圧(前)"), rear = Spec(name: "空気圧(後)"), oil = Spec(name: "オイルグレード")
        try store.save([front, oil], of: bike.id)
        try store.save([front, oil, rear], of: bike.id, replacing: [front, oil])
        var draft = front
        draft.value = "200"

        // act
        try store.save([draft], of: bike.id, replacing: [front, oil])

        // assert
        #expect(store.specs(of: bike.id) == [draft, rear])
    }

    // MARK: 変更の通知

    @Test func 書き込むと読んだ側に通知が届く() async throws {
        // act & assert
        await confirmation { confirm in
            await withCheckedContinuation { continuation in
                withObservationTracking { _ = store.records(of: bike.id) } onChange: {
                    confirm()
                    continuation.resume()
                }
                try? store.save(Refueling(date: day(1), odometer: 100, liters: 5), of: bike.id)
            }
        }
        #expect(store.records(of: bike.id).count == 1)
    }
}
