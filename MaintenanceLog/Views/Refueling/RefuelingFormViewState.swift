import Foundation
import Observation

/// 給油の入力と詳細
@Observable final class RefuelingFormViewState: Identifiable {
    struct Draft: Equatable {
        var date: Date
        var odometer: Int? = nil
        var liters: Double? = nil
        var fuelType: FuelType? = nil
        var amount: Int? = nil
        var station = ""
        var coordinate: Coordinate? = nil
    }

    enum Search { case idle, searching, notFound, failed, denied, approximate }

    let autosave: AutosaveViewState<Draft, Refueling>
    /// 近い順
    private(set) var stations: [Station] = []
    private(set) var search = Search.idle

    let isNew: Bool
    let today: Date
    private var location: Coordinate? = nil
    private let refuelingID: Refueling.ID
    private let vehicleID: Vehicle.ID
    private let dependencies: Dependencies

    /// 新しい給油
    convenience init(_ dependencies: Dependencies, of vehicleID: Vehicle.ID) {
        let fuelType = dependencies.store.refuelings(of: vehicleID).first?.fuelType
        self.init(dependencies, UUID(), isNew: true, Draft(date: dependencies.now().day, fuelType: fuelType), of: vehicleID)
    }

    convenience init(_ dependencies: Dependencies, editing id: Refueling.ID, of vehicleID: Vehicle.ID) {
        self.init(dependencies, id, isNew: false, Draft(date: dependencies.now().day), of: vehicleID)
    }

    private init(_ dependencies: Dependencies, _ id: Refueling.ID, isNew: Bool, _ initial: Draft, of vehicleID: Vehicle.ID) {
        self.dependencies = dependencies
        self.vehicleID = vehicleID
        self.isNew = isNew
        refuelingID = id
        today = dependencies.now()
        let store = dependencies.store
        autosave = AutosaveViewState(initial, isNew: isNew, .init(
            stored: { store.refueling(id) }, save: { try store.save($0, of: vehicleID, replacing: $1) },
            draft: { Draft($0) }, value: { $0.refueling(id) }
        ))
    }

    var vehicleName: String { dependencies.store.vehicle(vehicleID)?.name ?? "" }

    var draft: Draft {
        get { autosave.draft }
        set {
            let date = draft.date
            autosave.draft = newValue
            if date != newValue.date { fillStation() }
        }
    }

    func delete() throws {
        try autosave.remove { try dependencies.store.delete(Record.ID(kind: .refueling, value: refuelingID)) }
    }

    // MARK: ほかの記録と比べる

    /// 走行距離が分かる記録のうち、選んだ日付までで最も新しいもの
    var latest: Record? {
        dependencies.store.records(of: vehicleID).first { $0.id.value != refuelingID && $0.odometer != nil && $0.date <= draft.date }
    }

    /// 前の給油からの距離と燃費
    var result: FuelEconomy.Point? {
        guard let refueling = autosave.value else { return nil }
        let others = dependencies.store.refuelings(of: vehicleID).filter { $0.id != refuelingID }
        return FuelEconomy(others + [refueling]).points.first { $0.id == refuelingID }
    }

    var conflict: OdometerConflict? {
        autosave.value.flatMap { OdometerConflict(.refueling($0), among: dependencies.store.records(of: vehicleID)) }
    }

    // MARK: スタンド

    /// 過去の給油をあとから入力するときは、いまいる場所を使わない
    private var usesLocation: Bool { Calendar.current.isDate(draft.date, inSameDayAs: today) }

    func findStations() async {
        guard isNew else {
            if let coordinate = draft.coordinate { stations = (try? await dependencies.stationFinder.stations(near: coordinate)) ?? [] }
            return
        }
        search = .searching
        do {
            // これより誤差が大きいと、隣の店の名前が入ってしまう
            for try await location in dependencies.locator.locations() where location.accuracy <= 100 {
                self.location = location.coordinate
                fillStation()
                await findStations(near: usesLocation ? location.coordinate : nil)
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

    private func fillStation() {
        guard isNew else { return }
        let nearest = stations.first { $0.distance <= 100 }
        autosave.prefill(\.station, usesLocation ? nearest?.name ?? "" : "")
        autosave.prefill(\.coordinate, usesLocation ? location : nil)
    }
}

private extension RefuelingFormViewState.Draft {
    init(_ refueling: Refueling) {
        self.init(
            date: refueling.date, odometer: refueling.odometer, liters: refueling.liters, fuelType: refueling.fuelType,
            amount: refueling.amount, station: refueling.station, coordinate: refueling.coordinate
        )
    }

    /// 必須の項目がそろい、どの値も正しい範囲に入るまでnil
    func refueling(_ id: Refueling.ID) -> Refueling? {
        guard let odometer, let liters = liters.map({ ($0 * 100).rounded() / 100 }),
              odometer.isStorable, 0 < liters, (amount ?? 0).isStorable else { return nil }
        return Refueling(
            id: id, date: date.day, odometer: odometer, liters: liters, fuelType: fuelType, amount: amount,
            station: station.trimmed, coordinate: coordinate
        )
    }
}
