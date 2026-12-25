import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct RefuelingFormViewStateTests {
    private let bike = Vehicle(name: "CB150R")
    private let here = Coordinate(latitude: 35.78, longitude: 139.27)
    private let near = [Station(id: "a", name: "ENEOS", distance: 30), Station(id: "b", name: "出光", distance: 60)]

    private func dependencies(locator: FakeLocator = FakeLocator(), stations: [Station] = []) throws -> Dependencies {
        let dependencies = try Dependencies.test(locator: locator, stationFinder: FakeStationFinder(result: .success(stations)))
        try dependencies.store.save(bike)
        return dependencies
    }

    private func save(_ state: RefuelingFormViewState, in dependencies: Dependencies) throws -> Refueling? {
        state.draft.odometer = 100
        state.draft.liters = 5
        state.autosave.save()
        return dependencies.store.refuelings(of: bike.id).first
    }

    // MARK: 保存

    @Test func 走行距離と給油量がそろうまで保存できない() throws {
        let state = RefuelingFormViewState(try dependencies(), of: bike.id)
        #expect(state.autosave.value == nil)
        state.draft.odometer = 12_345
        #expect(state.autosave.value == nil)
        state.draft.liters = 8.5
        #expect(state.autosave.value != nil)
    }

    @Test func 正しくない数では保存できない() throws {
        let state = RefuelingFormViewState(try dependencies(), of: bike.id)
        state.draft.odometer = 12_345
        state.draft.liters = 0
        #expect(state.autosave.value == nil)
        state.draft.liters = 0.004
        #expect(state.autosave.value == nil)
        state.draft.liters = 8.5
        state.draft.amount = -1
        #expect(state.autosave.value == nil)
        state.draft.amount = .max
        #expect(state.autosave.value == nil)
        state.draft.amount = nil
        state.draft.odometer = -5
        #expect(state.autosave.value == nil)
    }

    @Test func 新しい給油を保存する() throws {
        let dependencies = try dependencies()
        let state = RefuelingFormViewState(dependencies, of: bike.id)
        state.draft.odometer = 12_345
        state.draft.liters = 8.534
        state.draft.amount = 1_450
        state.draft.station = " ENEOS \n"
        state.autosave.save()

        let saved = try #require(dependencies.store.refuelings(of: bike.id).first)
        #expect(saved == Refueling(id: saved.id, date: day(0), odometer: 12_345, liters: 8.53, amount: 1_450, station: "ENEOS"))
    }

    @Test(arguments: [8.29, 1.15, 8.53]) func 小数第2位までの給油量はそのまま保存する(_ liters: Double) throws {
        let dependencies = try dependencies()
        let state = RefuelingFormViewState(dependencies, of: bike.id)
        state.draft.odometer = 100
        state.draft.liters = liters
        state.autosave.save()
        #expect(dependencies.store.refuelings(of: bike.id).map(\.liters) == [liters])
    }

    @Test func 油種は前回と同じものを入れておく() throws {
        let dependencies = try dependencies()
        try dependencies.store.save(Refueling(date: day(-20), odometer: 100, liters: 5, fuelType: .regular), of: bike.id)
        try dependencies.store.save(Refueling(date: day(-10), odometer: 200, liters: 5, fuelType: .premium), of: bike.id)
        #expect(RefuelingFormViewState(dependencies, of: bike.id).draft.fuelType == .premium)
    }

    @Test func 編集すると同じ記録を書き換える() throws {
        let dependencies = try dependencies()
        let refueling = Refueling(date: day(-10), odometer: 1_000, liters: 5, fuelType: .regular, amount: 900, station: "出光", coordinate: here)
        try dependencies.store.save(refueling, of: bike.id)
        let state = RefuelingFormViewState(dependencies, editing: refueling.id, of: bike.id)
        #expect(state.conflict == nil)
        state.draft.liters = 5.5
        state.autosave.save()

        var expected = refueling
        expected.liters = 5.5
        #expect(dependencies.store.refuelings(of: bike.id) == [expected])
    }

    // MARK: 走行距離の目安

    @Test func 選んだ日付までで最も新しい走行距離を全種類の記録から探す() throws {
        let dependencies = try dependencies()
        let store = dependencies.store
        let state = RefuelingFormViewState(dependencies, of: bike.id)
        #expect(state.latest == nil)
        try store.save(Refueling(date: day(-20), odometer: 1_000, liters: 5), of: bike.id)
        try store.save(Inspection(kind: .oneYear, date: day(-10), odometer: 1_300), of: bike.id)
        try store.save(Maintenance(date: day(-5), title: "オイル交換", odometer: 1_500), of: bike.id)
        try store.save(Maintenance(date: day(-1), title: "自動車税"), of: bike.id)
        #expect(state.latest?.odometer == 1_500)
        state.draft.date = day(-5)
        #expect(state.latest?.odometer == 1_500)
        state.draft.date = day(-6)
        #expect(state.latest?.odometer == 1_300)
        state.draft.date = day(-30)
        #expect(state.latest == nil)
    }

    @Test func 直している給油そのものは直近の走行距離にしない() throws {
        let dependencies = try dependencies()
        let refueling = Refueling(date: day(-1), odometer: 1_200, liters: 5)
        try dependencies.store.save(Refueling(date: day(-9), odometer: 1_000, liters: 5), of: bike.id)
        try dependencies.store.save(refueling, of: bike.id)
        #expect(RefuelingFormViewState(dependencies, editing: refueling.id, of: bike.id).latest?.odometer == 1_000)
    }

    // MARK: 打ち間違いに気づく

    @Test func 入力しながら距離と燃費を確かめられる() throws {
        let dependencies = try dependencies()
        try dependencies.store.save(Refueling(date: day(-10), odometer: 1_000, liters: 5), of: bike.id)
        let state = RefuelingFormViewState(dependencies, of: bike.id)
        state.draft.odometer = 1_240
        #expect(state.result == nil)
        state.draft.liters = 6
        #expect(state.result?.distance == 240)
        #expect(state.result?.kilometersPerLiter == 40)
        #expect(state.conflict == nil)
        state.draft.odometer = 900
        #expect(state.result == nil)
        #expect(state.conflict?.odometer == 1_000)
    }

    @Test func 編集中の燃費は直した走行距離で計算する() throws {
        let dependencies = try dependencies()
        let refueling = Refueling(date: day(-1), odometer: 1_200, liters: 5)
        try dependencies.store.save(Refueling(date: day(-9), odometer: 1_000, liters: 5), of: bike.id)
        try dependencies.store.save(refueling, of: bike.id)
        let state = RefuelingFormViewState(dependencies, editing: refueling.id, of: bike.id)
        state.draft.odometer = 1_250
        #expect(state.result?.distance == 250)
    }

    @Test func 保存した給油の燃費と食い違いを出す() throws {
        let dependencies = try dependencies()
        let refueling = Refueling(date: day(-5), odometer: 1_200, liters: 5)
        try dependencies.store.save(Refueling(date: day(-9), odometer: 1_000, liters: 5), of: bike.id)
        try dependencies.store.save(refueling, of: bike.id)
        let state = RefuelingFormViewState(dependencies, editing: refueling.id, of: bike.id)
        #expect(state.result?.kilometersPerLiter == 40)
        #expect(state.conflict == nil)

        try dependencies.store.save(Maintenance(date: day(-1), title: "洗車", odometer: 1_100), of: bike.id)
        #expect(state.conflict?.odometer == 1_100)
    }

    // MARK: スタンド

    @Test func 近くのスタンドの名前と現在地が入る() async throws {
        let dependencies = try dependencies(stations: near)
        let state = RefuelingFormViewState(dependencies, of: bike.id)
        await state.findStations()
        #expect(state.draft.station == "ENEOS")
        #expect(state.stations == near)
        #expect(state.search == .idle)
        #expect(!state.autosave.isEdited)
        #expect(try save(state, in: dependencies)?.coordinate == here)
    }

    @Test func 離れたスタンドは候補に出すだけにする() async throws {
        let state = RefuelingFormViewState(try dependencies(stations: [Station(id: "a", name: "ENEOS", distance: 180)]), of: bike.id)
        await state.findStations()
        #expect(state.draft.station.isEmpty)
        #expect(state.stations.count == 1)
    }

    @Test func 誤差が百メートルより大きい現在地は使わない() async throws {
        let dependencies = try dependencies(locator: FakeLocator(values: [Location(coordinate: here, accuracy: 101)]), stations: near)
        let state = RefuelingFormViewState(dependencies, of: bike.id)
        await state.findStations()
        #expect(state.draft.station.isEmpty)
        #expect(state.stations.isEmpty)
        #expect(state.search == .failed)
        #expect(try save(state, in: dependencies)?.coordinate == nil)
    }

    @Test func より正確な現在地が取れたら置き換える() async throws {
        let rough = Location(coordinate: Coordinate(latitude: 35.7, longitude: 139.2), accuracy: 90)
        let dependencies = try dependencies(locator: FakeLocator(values: [rough, Location(coordinate: here, accuracy: 10)]), stations: near)
        let state = RefuelingFormViewState(dependencies, of: bike.id)
        await state.findStations()
        #expect(state.draft.station == "ENEOS")
        #expect(try save(state, in: dependencies)?.coordinate == here)
    }

    @Test func 先に入力した店の名前は書き換えない() async throws {
        let state = RefuelingFormViewState(try dependencies(stations: near), of: bike.id)
        state.draft.station = "農協"
        await state.findStations()
        #expect(state.draft.station == "農協")
    }

    @Test func 日付を今日以外に変えると自動で入れたスタンドと座標を消す() async throws {
        let dependencies = try dependencies(stations: near)
        let state = RefuelingFormViewState(dependencies, of: bike.id)
        await state.findStations()
        state.draft.date = day(-1)
        #expect(state.draft.station.isEmpty)
        state.draft.date = day(0)
        #expect(state.draft.station == "ENEOS")
        state.draft.date = day(-1)
        #expect(try save(state, in: dependencies)?.coordinate == nil)
    }

    @Test func 日付を変えたあとに現在地が届いても使わない() async throws {
        let dependencies = try dependencies(stations: near)
        let state = RefuelingFormViewState(dependencies, of: bike.id)
        state.draft.date = day(-1)
        await state.findStations()
        #expect(state.draft.station.isEmpty)
        #expect(try save(state, in: dependencies)?.coordinate == nil)
    }

    @Test func 日付を変えても自分で入力した店の名前は残る() async throws {
        let state = RefuelingFormViewState(try dependencies(stations: near), of: bike.id)
        await state.findStations()
        state.draft.station = "農協"
        state.draft.date = day(-1)
        #expect(state.draft.station == "農協")
    }

    @Test func 自分で消した店の名前は入れ直さない() async throws {
        let state = RefuelingFormViewState(try dependencies(stations: near), of: bike.id)
        await state.findStations()
        state.draft.station = ""
        state.draft.date = day(-1)
        state.draft.date = day(0)
        #expect(state.draft.station.isEmpty)
    }

    @Test(arguments: [(LocatorFailure.denied, RefuelingFormViewState.Search.denied), (.approximate, .approximate)])
    func 位置情報が許可されていなくても保存できる(_ failure: LocatorFailure, _ search: RefuelingFormViewState.Search) async throws {
        let dependencies = try dependencies(locator: FakeLocator(values: [], failure: failure))
        let state = RefuelingFormViewState(dependencies, of: bike.id)
        await state.findStations()
        #expect(state.search == search)
        #expect(try save(state, in: dependencies) != nil)
    }

    @Test func スタンドを探せなくても現在地は残る() async throws {
        let dependencies = try Dependencies.test(stationFinder: FakeStationFinder(result: .failure(CocoaError(.featureUnsupported))))
        try dependencies.store.save(bike)
        let state = RefuelingFormViewState(dependencies, of: bike.id)
        await state.findStations()
        #expect(state.search == .failed)
        #expect(try save(state, in: dependencies)?.coordinate == here)
    }

    @Test func 編集で記録した場所を消せる() throws {
        let dependencies = try dependencies()
        let refueling = Refueling(date: day(0), odometer: 1_000, liters: 5, coordinate: here)
        try dependencies.store.save(refueling, of: bike.id)
        let state = RefuelingFormViewState(dependencies, editing: refueling.id, of: bike.id)
        state.draft.coordinate = nil
        #expect(state.autosave.isEdited)
        state.autosave.save()
        #expect(dependencies.store.refueling(refueling.id)?.coordinate == nil)
    }

    @Test func 編集では記録した座標の近くを探し店の名前と座標は変えない() async throws {
        let dependencies = try dependencies(locator: FakeLocator(values: [], failure: LocatorFailure.denied), stations: near)
        let refueling = Refueling(date: day(-10), odometer: 1_000, liters: 5, station: "農協", coordinate: Coordinate(latitude: 35, longitude: 139))
        try dependencies.store.save(refueling, of: bike.id)
        let state = RefuelingFormViewState(dependencies, editing: refueling.id, of: bike.id)
        await state.findStations()
        #expect(state.stations == near)
        #expect(state.search == .idle)
        state.draft.date = day(-9)
        state.autosave.save()

        var expected = refueling
        expected.date = day(-9)
        #expect(dependencies.store.refuelings(of: bike.id) == [expected])
    }
}
