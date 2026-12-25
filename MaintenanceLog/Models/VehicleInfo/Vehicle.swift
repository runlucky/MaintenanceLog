import Foundation

nonisolated struct Vehicle: Identifiable, Hashable, Sendable {
    var id = UUID()
    var name = ""
    var kind = VehicleKind.motorcycle
    var frameNumber = ""
    var plateNumber = ""
    var photo: Attachment? = nil
}

nonisolated enum VehicleKind: String, CaseIterable, Sendable {
    /// 126cc以上のバイク
    case motorcycle
    /// 125cc以下の原付
    case moped
    case bicycle
    case car

    var recordKinds: [RecordKind] {
        switch self {
        case .motorcycle: [.refueling, .maintenance, .inspection]
        case .moped, .car: [.refueling, .maintenance]
        case .bicycle: [.maintenance]
        }
    }
}
