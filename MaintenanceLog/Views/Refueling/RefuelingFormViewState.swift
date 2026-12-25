import Foundation
import Observation

@Observable final class RefuelingFormViewState: FormViewState {
    struct Draft: Equatable {
        var date: Date
        var odometer: Int? = nil
        var liters: Double? = nil
        var fuelType: FuelType? = nil
        var amount: Int? = nil
        var station = ""
        /// 記録してある場所。編集するときだけ入る
        var coordinate: Coordinate? = nil
    }

    enum Search { case idle, searching, notFound, failed, denied, approximate }

    var draft: Draft {
        didSet { if oldValue.date != draft.date { fillStation() } }
    }
    /// 近い順
    private(set) var stations: [Station] = []
    private(set) var search = Search.idle

    let today: Date
    private let editing: Refueling?
    private var original: Draft
    private var location: Coordinate? = nil
    private let refuelingID: Refueling.ID
    private let vehicleID: Vehicle.ID
    private let dependencies: Dependencies

    init(_ dependencies: Dependencies, of vehicleID: Vehicle.ID) {
        self.dependencies = dependencies
        self.vehicleID = vehicleID
        editing = nil
        refuelingID = UUID()
        today = dependencies.now()
        let draft = Draft(date: today.day, fuelType: dependencies.store.refuelings(of: vehicleID).first?.fuelType)
        self.draft = draft
        original = draft
    }

    init(_ dependencies: Dependencies, editing refueling: Refueling, of vehicleID: Vehicle.ID) {
        self.dependencies = dependencies
        self.vehicleID = vehicleID
        editing = refueling
        refuelingID = refueling.id
        today = dependencies.now()
        let draft = Draft(
            date: refueling.date, odometer: refueling.odometer, liters: refueling.liters,
            fuelType: refueling.fuelType, amount: refueling.amount, station: refueling.station, coordinate: refueling.coordinate
        )
        self.draft = draft
        original = draft
    }

    var vehicleName: String { dependencies.store.vehicle(vehicleID)?.name ?? "" }

    var isNew: Bool { editing == nil }

    var isEdited: Bool { draft != original }

    var canSave: Bool { refueling != nil }

    /// 必須の項目がそろい、どの値も正しい範囲に入るまでnil
    private var refueling: Refueling? {
        guard let odometer = draft.odometer, let liters = draft.liters.map({ ($0 * 100).rounded() / 100 }),
              odometer.isStorable, 0 < liters, (draft.amount ?? 0).isStorable else { return nil }
        return Refueling(
            id: refuelingID, date: draft.date, odometer: odometer, liters: liters, fuelType: draft.fuelType, amount: draft.amount,
            station: draft.station.trimmed, coordinate: coordinate
        )
    }

    /// 走行距離が分かる記録のうち、選んだ日付までで最も新しいもの
    var latest: Record? {
        dependencies.store.records(of: vehicleID).first { $0.id.value != refuelingID && $0.odometer != nil && $0.date <= draft.date }
    }

    /// 前の給油からの距離と燃費
    var result: FuelEconomy.Point? {
        guard let refueling else { return nil }
        let others = dependencies.store.refuelings(of: vehicleID).filter { $0.id != refuelingID }
        return FuelEconomy(others + [refueling]).points.first { $0.id == refuelingID }
    }

    var conflict: OdometerConflict? {
        refueling.flatMap { OdometerConflict(.refueling($0), among: dependencies.store.records(of: vehicleID)) }
    }

    func save() throws {
        guard let refueling else { return }
        try dependencies.store.save(refueling, of: vehicleID, replacing: editing)
    }

    // MARK: スタンド

    /// 過去の給油をあとから入力するときは、いまいる場所を使わない
    private var usesLocation: Bool { Calendar.current.isDate(draft.date, inSameDayAs: today) }

    private var coordinate: Coordinate? {
        guard isNew else { return draft.coordinate }
        return usesLocation ? location : nil
    }

    func findStations() async {
        search = .searching
        guard isNew else { return await findStations(near: draft.coordinate) }
        do {
            // これより誤差が大きいと、隣の店の名前が入ってしまう
            for try await location in dependencies.locator.locations() where location.accuracy <= 100 {
                self.location = location.coordinate
                await findStations(near: coordinate)
            }
            if location == nil { search = .failed }
        } catch LocatorFailure.denied {
            search = .denied
        } catch LocatorFailure.approximate {
            search = .approximate
        } catch {
            search = .failed
        }
    }

    private func findStations(near coordinate: Coordinate?) async {
        guard let coordinate else { return search = .idle }
        do {
            stations = try await dependencies.stationFinder.stations(near: coordinate)
            search = stations.isEmpty ? .notFound : .idle
            fillStation()
        } catch {
            search = .failed
        }
    }

    /// 自分で入力した名前は変えない
    private func fillStation() {
        guard isNew, draft.station == original.station else { return }
        original.station = if usesLocation, let nearest = stations.first, nearest.distance <= 100 { nearest.name } else { "" }
        draft.station = original.station
    }
}
