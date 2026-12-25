import Foundation
import SwiftData

// iCloudに出したあとは、型と属性の名前を変えたり消したりできない。足すことだけできる。

@Model final class VehicleEntity {
    var id: UUID = UUID()
    var createdAt: Date = Date.distantPast
    var name: String = ""
    var kind: String = ""
    var frameNumber: String = ""
    var plateNumber: String = ""
    /// 使うのは最後の1枚だけ
    @Relationship(deleteRule: .cascade, inverse: \AttachmentEntity.vehicle) var photos: [AttachmentEntity]? = []
    @Relationship(deleteRule: .cascade, inverse: \RefuelingEntity.vehicle) var refuelings: [RefuelingEntity]? = []
    @Relationship(deleteRule: .cascade, inverse: \MaintenanceEntity.vehicle) var maintenances: [MaintenanceEntity]? = []
    @Relationship(deleteRule: .cascade, inverse: \InspectionEntity.vehicle) var inspections: [InspectionEntity]? = []
    @Relationship(deleteRule: .cascade, inverse: \SpecEntity.vehicle) var specs: [SpecEntity]? = []

    init(id: UUID) { self.id = id }
}

@Model final class RefuelingEntity {
    var id: UUID = UUID()
    var date: Date = Date.distantPast
    var odometer: Int = 0
    var liters: Double = 0
    var fuelType: String? = nil
    var amount: Int? = nil
    var station: String = ""
    var latitude: Double? = nil
    var longitude: Double? = nil
    var vehicle: VehicleEntity? = nil

    init(id: UUID) { self.id = id }
}

@Model final class MaintenanceEntity {
    var id: UUID = UUID()
    var date: Date = Date.distantPast
    var title: String = ""
    var odometer: Int? = nil
    var memo: String = ""
    var amount: Int? = nil
    var intervalDistance: Int? = nil
    var intervalMonths: Int? = nil
    @Relationship(deleteRule: .cascade, inverse: \AttachmentEntity.maintenance) var photos: [AttachmentEntity]? = []
    var vehicle: VehicleEntity? = nil

    init(id: UUID) { self.id = id }
}

@Model final class InspectionEntity {
    var id: UUID = UUID()
    var kind: String = ""
    var date: Date = Date.distantPast
    var odometer: Int? = nil
    var frameNumber: String = ""
    var plateNumber: String = ""
    var results: Data = Data()
    var inspectorIsOwner: Bool = true
    var inspectorName: String = ""
    var inspectorAddress: String = ""
    var mechanicIsOwner: Bool = true
    /// 点検した人と同じならnil
    var mechanicName: String? = nil
    var mechanicAddress: String = ""
    var summary: String = ""
    var servicedOn: Date? = nil
    var amount: Int? = nil
    var isCompleted: Bool = false
    @Relationship(deleteRule: .cascade, inverse: \AttachmentEntity.inspection) var attachments: [AttachmentEntity]? = []
    var vehicle: VehicleEntity? = nil

    init(id: UUID) { self.id = id }
}

@Model final class SpecEntity {
    var id: UUID = UUID()
    var position: Int = 0
    var name: String = ""
    var value: String = ""
    var vehicle: VehicleEntity? = nil

    init(id: UUID) { self.id = id }
}

@Model final class AttachmentEntity {
    var id: UUID = UUID()
    var position: Int = 0
    var kind: String = ""
    var fileName: String = ""
    @Attribute(.externalStorage) var data: Data? = nil
    var vehicle: VehicleEntity? = nil
    var maintenance: MaintenanceEntity? = nil
    var inspection: InspectionEntity? = nil

    init(id: UUID) { self.id = id }
}
