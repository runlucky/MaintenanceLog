import Foundation
import SwiftData
import Testing
@testable import MaintenanceLog

/// 新しいバージョンのアプリが入れた、このバージョンの知らない値の扱い
@Suite struct StoredFormatTests {
    private let url = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).store")
    private let vehicleID = UUID()
    private let recordID = UUID()
    private let evening = day(0).addingTimeInterval(18 * 3_600)
    private let results = #"{"brake.disc.wear":["good"],"brake.pad.wear":["polished","replaced"],"future.item":["future"]}"#

    /// 値をそのまま書き込んだデータベースを開く
    private func store(_ insert: (ModelContext, VehicleEntity) -> Void) throws -> RecordStore {
        let configuration = ModelConfiguration(url: url, cloudKitDatabase: .none)
        let context = ModelContext(try ModelContainer(for: VehicleEntity.self, configurations: configuration))
        let vehicle = VehicleEntity(id: vehicleID)
        vehicle.kind = "motorcycle"
        context.insert(vehicle)
        insert(context, vehicle)
        try context.save()
        return try RecordStore(configuration)
    }

    private func refueling(_ edit: (RefuelingEntity) -> Void) throws -> RecordStore {
        try store { context, vehicle in
            let refueling = RefuelingEntity(id: recordID)
            context.insert(refueling)
            refueling.vehicle = vehicle
            edit(refueling)
        }
    }

    private func inspection(kind: String = "oneYear", results: String = "{}") throws -> RecordStore {
        try store { context, vehicle in
            let inspection = InspectionEntity(id: recordID)
            context.insert(inspection)
            inspection.kind = kind
            inspection.results = Data(results.utf8)
            inspection.vehicle = vehicle
        }
    }

    private func maintenanceWithMovie() throws -> RecordStore {
        try store { context, vehicle in
            let maintenance = MaintenanceEntity(id: recordID)
            context.insert(maintenance)
            maintenance.vehicle = vehicle
            let movie = AttachmentEntity(id: UUID())
            context.insert(movie)
            movie.kind = "movie"
            movie.maintenance = maintenance
        }
    }

    private func raw<Value>(_ read: (ModelContext) throws -> Value) throws -> Value {
        try read(ModelContext(ModelContainer(for: VehicleEntity.self, configurations: ModelConfiguration(url: url, cloudKitDatabase: .none))))
    }

    // MARK: 乗り物

    @Test func 知らない種類の乗り物は車として扱う() throws {
        // arrange
        let store = try store { $1.kind = "trike" }

        // act
        let vehicle = store.vehicle(vehicleID)

        // assert
        #expect(vehicle?.kind == .car)
    }

    @Test func 乗り物のほかの欄を変えても知らない種類を書き換えない() throws {
        // arrange
        let store = try store { $1.kind = "trike" }
        var vehicle = try #require(store.vehicle(vehicleID))
        vehicle.name = "トライク"

        // act
        try store.save(vehicle, replacing: store.vehicle(vehicleID))

        // assert
        #expect(try raw { try $0.fetch(FetchDescriptor<VehicleEntity>()).map(\.kind) } == ["trike"])
    }

    @Test func 知らない種類の乗り物も種類を選び直せる() throws {
        // arrange
        let store = try store { $1.kind = "trike" }
        var vehicle = try #require(store.vehicle(vehicleID))
        vehicle.kind = .moped

        // act
        try store.save(vehicle, replacing: store.vehicle(vehicleID))

        // assert
        #expect(store.vehicle(vehicleID)?.kind == .moped)
    }

    // MARK: 給油

    @Test func 知らない油種は空欄にする() throws {
        // arrange
        let store = try refueling { $0.fuelType = "E85" }

        // act
        let refueling = try #require(store.refueling(recordID))

        // assert
        #expect(refueling.fuelType == nil)
    }

    @Test func 知らない油種は書き換えない() throws {
        // arrange
        let store = try refueling { $0.fuelType = "E85" }
        var refueling = try #require(store.refueling(recordID))
        refueling.odometer = 100

        // act
        try store.save(refueling, of: vehicleID, replacing: store.refueling(recordID))

        // assert
        #expect(try raw { try $0.fetch(FetchDescriptor<RefuelingEntity>()).map(\.fuelType) } == ["E85"])
    }

    @Test func 日付は時刻を除いて読む() throws {
        // arrange
        let store = try refueling { $0.date = evening }

        // act
        let refueling = store.refueling(recordID)

        // assert
        #expect(refueling?.date == day(0))
    }

    @Test func 日付を変えなければ前の時刻のまま残す() throws {
        // arrange
        let store = try refueling { $0.date = evening }
        var refueling = try #require(store.refueling(recordID))
        refueling.odometer = 100

        // act
        try store.save(refueling, of: vehicleID, replacing: store.refueling(recordID))

        // assert
        #expect(try raw { try $0.fetch(FetchDescriptor<RefuelingEntity>()).map(\.date) } == [evening])
    }

    @Test func 変えた日付は正午で書く() throws {
        // arrange
        let store = try refueling { $0.date = evening }
        var refueling = try #require(store.refueling(recordID))
        refueling.date = day(-1)

        // act
        try store.save(refueling, of: vehicleID, replacing: store.refueling(recordID))

        // assert
        #expect(try raw { try $0.fetch(FetchDescriptor<RefuelingEntity>()).map(\.date) } == [day(-1).addingTimeInterval(12 * 3_600)])
    }

    // MARK: 法定点検

    @Test func 知らない点検結果は除いて読む() throws {
        // arrange
        let store = try inspection(results: results)

        // act
        let inspection = store.inspection(recordID)

        // assert
        #expect(inspection?.results == ["brake.disc.wear": .good, "brake.pad.wear": .serviced([.replaced])])
    }

    @Test func 点検結果は変わった項目だけを書き換える() throws {
        // arrange
        let store = try inspection(results: results)
        var inspection = try #require(store.inspection(recordID))
        inspection.results["brake.disc.wear"] = .serviced([.cleaned, .adjusted])

        // act
        try store.save(inspection, of: vehicleID, replacing: store.inspection(recordID))

        // assert
        let saved = try raw { try $0.fetch(FetchDescriptor<InspectionEntity>()).map { String(decoding: $0.results, as: UTF8.self) } }
        #expect(saved == [#"{"brake.disc.wear":["adjusted","cleaned"],"brake.pad.wear":["polished","replaced"],"future.item":["future"]}"#])
    }

    @Test func 壊れた点検結果は空として読む() throws {
        // arrange
        let store = try inspection(results: "{")

        // act
        let inspection = try #require(store.inspection(recordID))

        // assert
        #expect(inspection.results.isEmpty)
    }

    @Test func 点検結果が壊れていたら上書きしない() throws {
        // arrange
        let store = try inspection(results: "{")
        var inspection = try #require(store.inspection(recordID))
        inspection.odometer = 100

        // act & assert
        #expect(throws: DecodingError.self) { try store.save(inspection, of: vehicleID) }
    }

    @Test func 知らない種類の点検は出さない() throws {
        // arrange
        let store = try inspection(kind: "sixMonth")

        // act
        let inspections = store.inspections(of: vehicleID)

        // assert
        #expect(inspections.isEmpty)
    }

    // MARK: 添付

    @Test func 知らない種類の添付は出さない() throws {
        // arrange
        let store = try maintenanceWithMovie()

        // act
        let maintenance = try #require(store.maintenance(recordID))

        // assert
        #expect(maintenance.photos.isEmpty)
    }

    @Test func 知らない種類の添付は消さずに残す() throws {
        // arrange
        let store = try maintenanceWithMovie()
        var maintenance = try #require(store.maintenance(recordID))
        maintenance.title = "オイル交換"

        // act
        try store.save(maintenance, of: vehicleID)

        // assert
        #expect(try raw { try $0.fetch(FetchDescriptor<MaintenanceEntity>()).map { $0.photos?.map(\.kind) } } == [["movie"]])
    }
}
