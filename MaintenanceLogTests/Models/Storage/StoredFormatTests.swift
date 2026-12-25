import Foundation
import SwiftData
import Testing
@testable import MaintenanceLog

/// 新しいバージョンのアプリが入れた、このバージョンの知らない値の扱い
@Suite struct StoredFormatTests {
    private let url = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).store")
    private let vehicleID = UUID()
    private let recordID = UUID()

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

    private func raw<Value>(_ read: (ModelContext) throws -> Value) throws -> Value {
        try read(ModelContext(ModelContainer(for: VehicleEntity.self, configurations: ModelConfiguration(url: url, cloudKitDatabase: .none))))
    }

    @Test func 知らない種類の乗り物は車として扱い種類を書き換えない() throws {
        let store = try store { $1.kind = "trike" }
        var vehicle = try #require(store.vehicle(vehicleID))
        #expect(vehicle.kind == .car)
        vehicle.name = "トライク"
        try store.save(vehicle, replacing: store.vehicle(vehicleID))
        #expect(try raw { try $0.fetch(FetchDescriptor<VehicleEntity>()).map(\.kind) } == ["trike"])

        vehicle.kind = .moped
        try store.save(vehicle, replacing: store.vehicle(vehicleID))
        #expect(store.vehicle(vehicleID)?.kind == .moped)
    }

    @Test func 知らない油種は書き換えない() throws {
        let store = try store { context, vehicle in
            let refueling = RefuelingEntity(id: recordID)
            context.insert(refueling)
            refueling.fuelType = "E85"
            refueling.vehicle = vehicle
        }
        var refueling = try #require(store.refueling(recordID))
        #expect(refueling.fuelType == nil)
        refueling.odometer = 100
        try store.save(refueling, of: vehicleID, replacing: store.refueling(recordID))
        #expect(try raw { try $0.fetch(FetchDescriptor<RefuelingEntity>()).map(\.fuelType) } == ["E85"])
    }

    @Test func 日付は時刻を除いて読み変えたときだけ正午で書く() throws {
        let evening = day(0).addingTimeInterval(18 * 3_600)
        let store = try store { context, vehicle in
            let refueling = RefuelingEntity(id: recordID)
            context.insert(refueling)
            refueling.date = evening
            refueling.vehicle = vehicle
        }
        var refueling = try #require(store.refueling(recordID))
        #expect(refueling.date == day(0))
        refueling.odometer = 100
        try store.save(refueling, of: vehicleID, replacing: store.refueling(recordID))
        #expect(try raw { try $0.fetch(FetchDescriptor<RefuelingEntity>()).map(\.date) } == [evening])

        refueling.date = day(-1)
        try store.save(refueling, of: vehicleID, replacing: store.refueling(recordID))
        #expect(try raw { try $0.fetch(FetchDescriptor<RefuelingEntity>()).map(\.date) } == [day(-1).addingTimeInterval(12 * 3_600)])
    }

    private func inspection(_ results: String) throws -> RecordStore {
        try store { context, vehicle in
            let inspection = InspectionEntity(id: recordID)
            context.insert(inspection)
            inspection.kind = "oneYear"
            inspection.results = Data(results.utf8)
            inspection.vehicle = vehicle
        }
    }

    @Test func 点検結果は変わった項目だけを書き換える() throws {
        let store = try inspection(#"{"brake.disc.wear":["good"],"brake.pad.wear":["polished","replaced"],"future.item":["future"]}"#)
        var inspection = try #require(store.inspection(recordID))
        #expect(inspection.results == ["brake.disc.wear": .good, "brake.pad.wear": .serviced([.replaced])])
        inspection.results["brake.disc.wear"] = .serviced([.cleaned, .adjusted])
        try store.save(inspection, of: vehicleID, replacing: store.inspection(recordID))

        let saved = try raw { try $0.fetch(FetchDescriptor<InspectionEntity>()).map { String(decoding: $0.results, as: UTF8.self) } }
        #expect(saved == [#"{"brake.disc.wear":["adjusted","cleaned"],"brake.pad.wear":["polished","replaced"],"future.item":["future"]}"#])
    }

    @Test func 点検結果が壊れていたら上書きしない() throws {
        let store = try inspection("{")
        var inspection = try #require(store.inspection(recordID))
        #expect(inspection.results.isEmpty)
        inspection.odometer = 100
        #expect(throws: DecodingError.self) { try store.save(inspection, of: vehicleID) }
    }

    @Test func 知らない種類の点検は出さない() throws {
        let store = try store { context, vehicle in
            let inspection = InspectionEntity(id: recordID)
            context.insert(inspection)
            inspection.kind = "sixMonth"
            inspection.vehicle = vehicle
        }
        #expect(store.inspections(of: vehicleID).isEmpty)
    }

    @Test func 知らない種類の添付は出さずに残す() throws {
        let store = try store { context, vehicle in
            let maintenance = MaintenanceEntity(id: recordID)
            context.insert(maintenance)
            maintenance.vehicle = vehicle
            let movie = AttachmentEntity(id: UUID())
            context.insert(movie)
            movie.kind = "movie"
            movie.maintenance = maintenance
        }
        var maintenance = try #require(store.maintenance(recordID))
        #expect(maintenance.photos.isEmpty)
        maintenance.title = "オイル交換"
        try store.save(maintenance, of: vehicleID)
        #expect(try raw { try $0.fetch(FetchDescriptor<MaintenanceEntity>()).map { $0.photos?.map(\.kind) } } == [["movie"]])
    }
}
