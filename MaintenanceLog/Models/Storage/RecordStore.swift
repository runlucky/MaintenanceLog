import Foundation
import OSLog
import SwiftData

/// 記録の読み書き。読むたびにデータベースから取り出すので、結果をほかの場所に保存しない
final class RecordStore {
    static let entities: [any PersistentModel.Type] = [
        VehicleEntity.self, RefuelingEntity.self, MaintenanceEntity.self, InspectionEntity.self, SpecEntity.self, AttachmentEntity.self,
    ]

    private let container: ModelContainer
    private let history: HistoryObserver

    init(_ configuration: ModelConfiguration) throws {
        container = try ModelContainer(for: Schema(Self.entities), configurations: configuration)
        history = try HistoryObserver(modelContainer: container)
    }

    /// 端末に保存し、iCloudで同期する
    static func onDevice() throws -> RecordStore {
        try RecordStore(ModelConfiguration(cloudKitDatabase: .automatic))
    }

    static func inMemory() throws -> RecordStore {
        try RecordStore(ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }

    // MARK: 読む

    /// 登録した順。読めなければ投げる。空を返すと、記録がすべて消えたように見える
    var vehicles: [Vehicle] {
        get throws {
            try fetch(sortBy: [SortDescriptor(\VehicleEntity.createdAt), SortDescriptor(\.id)], prefetching: [\.photos]).map { Vehicle($0) }
        }
    }

    func vehicle(_ id: Vehicle.ID) -> Vehicle? {
        fetchOrEmpty(#Predicate<VehicleEntity> { $0.id == id }).first.map { Vehicle($0) }
    }

    /// 新しい順
    func refuelings(of vehicleID: Vehicle.ID) -> [Refueling] {
        fetchOrEmpty(#Predicate<RefuelingEntity> { $0.vehicle?.id == vehicleID }, sortBy: [SortDescriptor(\.date, order: .reverse), SortDescriptor(\.id)])
            .map { Refueling($0) }
            .sorted { ($1.date, $1.odometer) < ($0.date, $0.odometer) }
    }

    /// 新しい順
    func maintenances(of vehicleID: Vehicle.ID) -> [Maintenance] {
        fetchOrEmpty(
            #Predicate<MaintenanceEntity> { $0.vehicle?.id == vehicleID },
            sortBy: [SortDescriptor(\.date, order: .reverse), SortDescriptor(\.id)], prefetching: [\.photos]
        )
        .map { Maintenance($0) }
    }

    /// 新しい順
    func inspections(of vehicleID: Vehicle.ID) -> [Inspection] {
        fetchOrEmpty(
            #Predicate<InspectionEntity> { $0.vehicle?.id == vehicleID },
            sortBy: [SortDescriptor(\.date, order: .reverse), SortDescriptor(\.id)], prefetching: [\.attachments]
        )
        .compactMap { Inspection($0) }
    }

    /// 全種類をまとめて新しい順。同じ日の中では、走行距離の大きい順
    func records(of vehicleID: Vehicle.ID) -> [Record] {
        (refuelings(of: vehicleID).map(Record.refueling)
            + maintenances(of: vehicleID).map(Record.maintenance)
            + inspections(of: vehicleID).map(Record.inspection))
            .sorted { ($1.date, $1.odometer ?? 0) < ($0.date, $0.odometer ?? 0) }
    }

    func refueling(_ id: Refueling.ID) -> Refueling? {
        fetchOrEmpty(#Predicate<RefuelingEntity> { $0.id == id }).first.map { Refueling($0) }
    }

    func maintenance(_ id: Maintenance.ID) -> Maintenance? {
        fetchOrEmpty(#Predicate<MaintenanceEntity> { $0.id == id }).first.map { Maintenance($0) }
    }

    func inspection(_ id: Inspection.ID) -> Inspection? {
        fetchOrEmpty(#Predicate<InspectionEntity> { $0.id == id }).first.flatMap { Inspection($0) }
    }

    func specs(of vehicleID: Vehicle.ID) -> [Spec] {
        fetchOrEmpty(#Predicate<SpecEntity> { $0.vehicle?.id == vehicleID }, sortBy: [SortDescriptor(\.position), SortDescriptor(\.id)]).map { Spec($0) }
    }

    /// 写真やPDFの中身。`mainContext`で読むと、開いた分がメモリに残り続ける
    func data(of attachment: Attachment) -> Data? {
        let id = attachment.id
        return attachment.newData ?? (try? ModelContext(container).first(#Predicate<AttachmentEntity> { $0.id == id })?.data)
    }

    // MARK: 書く
    //
    // `replacing`には、編集を始めたときの値を渡す。そこから変わった欄だけを書くので、編集中にほかの端末で変わった欄は残る。

    enum Failure: Error { case vehicleNotFound }

    /// 編集中にほかの端末で消された乗り物は、作り直さずに投げる
    func save(_ vehicle: Vehicle, replacing original: Vehicle? = nil) throws {
        let photos = [vehicle.photo].compactMap(\.self)
        try write(attaching: photos) { context in
            let id = vehicle.id
            if original != nil { _ = try context.vehicle(id) }
            let edit = try context.edit(#Predicate<VehicleEntity> { $0.id == id }, from: original, to: vehicle, orAdd: VehicleEntity(id: id))
            if edit.entity.createdAt == .distantPast { edit.entity.createdAt = .now }
            edit.write(\.name, to: \.name)
            edit.write(\.kind.rawValue, to: \.kind)
            edit.write(\.frameNumber, to: \.frameNumber)
            edit.write(\.plateNumber, to: \.plateNumber)
            if original?.photo != vehicle.photo {
                // 写真は1枚だけなので、ほかは消す
                let old = edit.entity.photos ?? []
                edit.entity.photos = context.update(old, from: old.map(\.id), to: photos)
            }
        }
    }

    func save(_ refueling: Refueling, of vehicleID: Vehicle.ID, replacing original: Refueling? = nil) throws {
        try write { context in
            let id = refueling.id
            let edit = try context.edit(#Predicate<RefuelingEntity> { $0.id == id }, from: original, to: refueling, orAdd: RefuelingEntity(id: id))
            edit.entity.vehicle = try context.vehicle(vehicleID)
            edit.write(\.date.noon, to: \.date)
            edit.write(\.odometer, to: \.odometer)
            edit.write(\.liters, to: \.liters)
            edit.write(\.fuelType?.rawValue, to: \.fuelType)
            edit.write(\.amount, to: \.amount)
            edit.write(\.station, to: \.station)
            edit.write(\.coordinate?.latitude, to: \.latitude)
            edit.write(\.coordinate?.longitude, to: \.longitude)
        }
    }

    func save(_ maintenance: Maintenance, of vehicleID: Vehicle.ID, replacing original: Maintenance? = nil) throws {
        try write(attaching: maintenance.photos) { context in
            let id = maintenance.id
            let edit = try context.edit(#Predicate<MaintenanceEntity> { $0.id == id }, from: original, to: maintenance, orAdd: MaintenanceEntity(id: id))
            edit.entity.vehicle = try context.vehicle(vehicleID)
            edit.write(\.date.noon, to: \.date)
            edit.write(\.title, to: \.title)
            edit.write(\.odometer, to: \.odometer)
            edit.write(\.memo, to: \.memo)
            edit.write(\.amount, to: \.amount)
            edit.write(\.interval.distance, to: \.intervalDistance)
            edit.write(\.interval.months, to: \.intervalMonths)
            edit.entity.photos = context.update(edit.entity.photos ?? [], from: original?.photos.map(\.id) ?? [], to: maintenance.photos)
        }
    }

    func save(_ inspection: Inspection, of vehicleID: Vehicle.ID, replacing original: Inspection? = nil) throws {
        try write(attaching: inspection.attachments) { context in
            let id = inspection.id
            let edit = try context.edit(#Predicate<InspectionEntity> { $0.id == id }, from: original, to: inspection, orAdd: InspectionEntity(id: id))
            edit.entity.vehicle = try context.vehicle(vehicleID)
            edit.write(\.kind.rawValue, to: \.kind)
            edit.write(\.date.noon, to: \.date)
            edit.write(\.odometer, to: \.odometer)
            edit.write(\.frameNumber, to: \.frameNumber)
            edit.write(\.plateNumber, to: \.plateNumber)
            edit.entity.results = try inspection.results.encoded(over: edit.entity.results, replacing: edit.old?.results)
            edit.write(\.inspector.isOwner, to: \.inspectorIsOwner)
            edit.write(\.inspector.name, to: \.inspectorName)
            edit.write(\.inspector.address, to: \.inspectorAddress)
            edit.write({ $0.mechanic?.isOwner ?? true }, to: \.mechanicIsOwner)
            edit.write(\.mechanic?.name, to: \.mechanicName)
            edit.write({ $0.mechanic?.address ?? "" }, to: \.mechanicAddress)
            edit.write(\.summary, to: \.summary)
            edit.write(\.servicedOn?.noon, to: \.servicedOn)
            edit.write(\.amount, to: \.amount)
            edit.write(\.isCompleted, to: \.isCompleted)
            edit.entity.attachments = context.update(edit.entity.attachments ?? [], from: original?.attachments.map(\.id) ?? [], to: inspection.attachments)
        }
    }

    /// 並び順は、渡した配列のとおりになる
    func save(_ specs: [Spec], of vehicleID: Vehicle.ID, replacing original: [Spec] = []) throws {
        try write { context in
            let vehicle = try context.vehicle(vehicleID)
            let removed = Set(original.map(\.id)).subtracting(specs.map(\.id))
            (vehicle.specs ?? []).filter { removed.contains($0.id) }.forEach(context.delete)
            for (position, spec) in specs.enumerated() {
                let id = spec.id
                let edit = try context.edit(#Predicate<SpecEntity> { $0.id == id }, from: original.first { $0.id == id }, to: spec, orAdd: SpecEntity(id: id))
                edit.entity.vehicle = vehicle
                edit.entity.position = position
                edit.write(\.name, to: \.name)
                edit.write(\.value, to: \.value)
            }
        }
    }

    func deleteVehicle(_ id: Vehicle.ID) throws {
        try write { try $0.first(#Predicate<VehicleEntity> { $0.id == id }).map($0.delete) }
    }

    func delete(_ id: Record.ID) throws {
        let value = id.value
        try write { context in
            switch id.kind {
            case .refueling: try context.first(#Predicate<RefuelingEntity> { $0.id == value }).map(context.delete)
            case .maintenance: try context.first(#Predicate<MaintenanceEntity> { $0.id == value }).map(context.delete)
            case .inspection: try context.first(#Predicate<InspectionEntity> { $0.id == value }).map(context.delete)
            }
        }
    }

    // MARK: 共通

    /// カウンタも読んでおくと、データが変わったときに、読んだ画面へ通知が届く
    private func fetch<Entity: PersistentModel>(
        _ predicate: Predicate<Entity>? = nil, sortBy: [SortDescriptor<Entity>] = [], prefetching: [PartialKeyPath<Entity>] = []
    ) throws -> [Entity] {
        _ = history.eventCounter
        var descriptor = FetchDescriptor(predicate: predicate, sortBy: sortBy)
        descriptor.relationshipKeyPathsForPrefetching = prefetching
        return try container.mainContext.fetch(descriptor)
    }

    private func fetchOrEmpty<Entity: PersistentModel>(
        _ predicate: Predicate<Entity>, sortBy: [SortDescriptor<Entity>] = [], prefetching: [PartialKeyPath<Entity>] = []
    ) -> [Entity] {
        do {
            return try fetch(predicate, sortBy: sortBy, prefetching: prefetching)
        } catch {
            Logger().error("記録を読めない: \(error)")
            return []
        }
    }

    /// 使い捨てのコンテキストに書き、失敗したら変更ごと捨てる。`rollback()`は、写真つきの記録を消したあとに呼ぶと落ちる
    private func write(attaching attachments: [Attachment] = [], _ changes: (ModelContext) throws -> Void) throws {
        try checkSpace(for: attachments)
        let context = ModelContext(container)
        context.autosaveEnabled = false
        try changes(context)
        try context.save()
    }

    /// 空き容量が足りないと、写真やPDFの保存はエラーを投げず、アプリごと落ちる。先に同じ大きさを書けるか試す
    private func checkSpace(for attachments: [Attachment]) throws {
        let size = attachments.compactMap(\.newData?.count).reduce(0, +)
        guard 0 < size else { return }
        let url = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        try Data(count: size + 10_000_000).write(to: url)
    }
}

/// 1件の書き換え
private struct Edit<Value, Entity: PersistentModel> {
    let old: Value?
    let new: Value
    let entity: Entity

    /// 変わっていなければ書かない。ほかの端末で変わった値も、このバージョンの知らない値も、そのまま残る
    func write<Field: Equatable>(_ field: (Value) -> Field, to property: ReferenceWritableKeyPath<Entity, Field>) {
        if old.map(field) != field(new) { entity[keyPath: property] = field(new) }
    }
}

private extension ModelContext {
    func first<Entity: PersistentModel>(_ predicate: Predicate<Entity>) throws -> Entity? {
        try fetch(FetchDescriptor(predicate: predicate)).first
    }

    func add<Entity: PersistentModel>(_ entity: Entity) -> Entity {
        insert(entity)
        return entity
    }

    /// まだないか、ほかの端末で消されていたら、すべての欄を書く
    func edit<Value, Entity: PersistentModel>(
        _ predicate: Predicate<Entity>, from old: Value?, to new: Value, orAdd added: @autoclosure () -> Entity
    ) throws -> Edit<Value, Entity> {
        if let entity = try first(predicate) { return Edit(old: old, new: new, entity: entity) }
        return Edit(old: nil, new: new, entity: add(added()))
    }

    func vehicle(_ id: Vehicle.ID) throws -> VehicleEntity {
        guard let entity = try first(#Predicate<VehicleEntity> { $0.id == id }) else { throw RecordStore.Failure.vehicleNotFound }
        return entity
    }

    /// `original`にあって`new`にないものだけを消す。編集中にほかの端末で足された添付は残る
    func update(_ old: [AttachmentEntity], from original: [Attachment.ID], to new: [Attachment]) -> [AttachmentEntity] {
        let removed = Set(original).subtracting(new.map(\.id))
        old.filter { removed.contains($0.id) }.forEach(delete)
        let kept = old.filter { entity in !removed.contains(entity.id) && !new.contains { $0.id == entity.id } }
        return kept + new.enumerated().compactMap { position, attachment in
            if let entity = old.first(where: { $0.id == attachment.id }) {
                entity.position = position
                return entity
            }
            // ほかの端末で消された添付は、中身がないので作り直せない
            guard let data = attachment.newData else { return nil }
            let entity = add(AttachmentEntity(id: attachment.id))
            entity.position = position
            entity.kind = attachment.kind.rawValue
            entity.fileName = attachment.fileName
            entity.data = data
            return entity
        }
    }
}

// MARK: 保存する形との変換
//
// 新しいバージョンのアプリが入れた、このバージョンの知らない値も届く。読めない値は、書き戻さずに残す。
// 日付は、時刻を除いて読み、正午にして書く。0時で書くと、時差が1時間あるだけの場所でも前の日に変わる。

private extension VehicleKind {
    /// 知らない種類は、法定点検のない「車」として扱う
    init(stored: String) { self = VehicleKind(rawValue: stored) ?? .car }
}

private extension Vehicle {
    init(_ entity: VehicleEntity) {
        self.init(
            id: entity.id, name: entity.name, kind: VehicleKind(stored: entity.kind),
            frameNumber: entity.frameNumber, plateNumber: entity.plateNumber, photo: [Attachment](entity.photos).last
        )
    }
}

private extension Refueling {
    init(_ entity: RefuelingEntity) {
        self.init(
            id: entity.id, date: entity.date.day, odometer: entity.odometer, liters: entity.liters,
            fuelType: entity.fuelType.flatMap(FuelType.init), amount: entity.amount, station: entity.station,
            coordinate: entity.latitude.flatMap { latitude in entity.longitude.map { Coordinate(latitude: latitude, longitude: $0) } }
        )
    }
}

private extension Maintenance {
    init(_ entity: MaintenanceEntity) {
        self.init(
            id: entity.id, date: entity.date.day, title: entity.title, odometer: entity.odometer, memo: entity.memo, amount: entity.amount,
            interval: ServiceInterval(distance: entity.intervalDistance, months: entity.intervalMonths),
            photos: [Attachment](entity.photos)
        )
    }
}

private extension Inspection {
    /// 知らない種類の点検はnil
    init?(_ entity: InspectionEntity) {
        guard let kind = InspectionKind(rawValue: entity.kind) else { return nil }
        self.init(
            id: entity.id, kind: kind, date: entity.date.day, odometer: entity.odometer,
            frameNumber: entity.frameNumber, plateNumber: entity.plateNumber,
            results: [InspectionItem.ID: InspectionResult](decoding: entity.results),
            inspector: Performer(isOwner: entity.inspectorIsOwner, name: entity.inspectorName, address: entity.inspectorAddress),
            mechanic: entity.mechanicName.map { Performer(isOwner: entity.mechanicIsOwner, name: $0, address: entity.mechanicAddress) },
            summary: entity.summary, servicedOn: entity.servicedOn?.day, amount: entity.amount,
            attachments: [Attachment](entity.attachments), isCompleted: entity.isCompleted
        )
    }
}

private extension Spec {
    init(_ entity: SpecEntity) {
        self.init(id: entity.id, name: entity.name, value: entity.value)
    }
}

private extension Attachment {
    /// 知らない種類の添付はnil
    init?(_ entity: AttachmentEntity) {
        guard let kind = Kind(rawValue: entity.kind) else { return nil }
        self.init(id: entity.id, kind: kind, fileName: entity.fileName)
    }
}

private extension [Attachment] {
    init(_ entities: [AttachmentEntity]?) {
        self = (entities ?? []).sorted { ($0.position, $0.id) < ($1.position, $1.id) }.compactMap { Attachment($0) }
    }
}

private extension InspectionResult {
    /// `["good"]`や`["replaced", "cleaned"]`のように並べた文字列
    var codes: [String] {
        switch self {
        case .good: ["good"]
        case .notApplicable: ["notApplicable"]
        case .omitted: ["omitted"]
        case .serviced(let actions): ServiceAction.allCases.filter(actions.contains).map(\.rawValue)
        }
    }

    /// 知らない文字列は無視する
    init?(codes: [String]) {
        switch codes {
        case ["good"]: self = .good
        case ["notApplicable"]: self = .notApplicable
        case ["omitted"]: self = .omitted
        default:
            let actions = Set(codes.compactMap(ServiceAction.init))
            guard !actions.isEmpty else { return nil }
            self = .serviced(actions)
        }
    }
}

/// 項目のIDをキーにしたJSONで保存する
private extension [InspectionItem.ID: InspectionResult] {
    init(decoding data: Data) {
        self = ((try? JSONDecoder().decode([String: [String]].self, from: data)) ?? [:]).compactMapValues { InspectionResult(codes: $0) }
    }

    /// `original`から変わった項目だけを差し替える。もとのJSONが壊れていたら、上書きせずに投げる
    func encoded(over old: Data, replacing original: Self?) throws -> Data {
        var codes = old.isEmpty ? [:] : try JSONDecoder().decode([String: [String]].self, from: old)
        let original = original ?? Self(decoding: old)
        for id in Set(original.keys).union(keys) where original[id] != self[id] { codes[id] = self[id]?.codes }
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return try encoder.encode(codes)
    }
}
