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

    /// 前の給油から200km走った給油を開く
    private func editing(in dependencies: Dependencies) throws -> RefuelingFormViewState {
        let refueling = Refueling(date: day(-5), odometer: 1_200, liters: 5)
        try dependencies.store.save(Refueling(date: day(-9), odometer: 1_000, liters: 5), of: bike.id)
        try dependencies.store.save(refueling, of: bike.id)
        return RefuelingFormViewState(dependencies, editing: refueling.id, of: bike.id)
    }

    /// 必須の項目を入れて保存する
    private func save(_ state: RefuelingFormViewState, in dependencies: Dependencies) throws -> Refueling {
        state.draft.odometer = 100
        state.draft.liters = 5
        state.autosave.save()
        return try #require(dependencies.store.refuelings(of: bike.id).first)
    }

    // MARK: 保存

    @Test(arguments: [nil, 12_345]) func 給油量がなければ保存できない(_ odometer: Int?) throws {
        // arrange
        let state = RefuelingFormViewState(try dependencies(), of: bike.id)

        // act
        state.draft.odometer = odometer

        // assert
        #expect(state.autosave.value == nil)
    }

    @Test func 走行距離と給油量がそろえば保存できる() throws {
        // arrange
        let state = RefuelingFormViewState(try dependencies(), of: bike.id)

        // act
        state.draft.odometer = 12_345
        state.draft.liters = 8.5

        // assert
        #expect(state.autosave.value != nil)
    }

    @Test(arguments: [(12_345, 0, nil), (12_345, 0.004, nil), (12_345, 8.5, -1), (12_345, 8.5, .max), (-5, 8.5, nil)] as [(Int, Double, Int?)])
    func 正しくない数では保存できない(_ odometer: Int, _ liters: Double, _ amount: Int?) throws {
        // arrange
        let state = RefuelingFormViewState(try dependencies(), of: bike.id)

        // act
        state.draft.odometer = odometer
        state.draft.liters = liters
        state.draft.amount = amount

        // assert
        #expect(state.autosave.value == nil)
    }

    @Test func 新しい給油を保存する() throws {
        // arrange
        let dependencies = try dependencies()
        let state = RefuelingFormViewState(dependencies, of: bike.id)
        state.draft.odometer = 12_345
        state.draft.liters = 8.534
        state.draft.amount = 1_450
        state.draft.station = " ENEOS \n"

        // act
        state.autosave.save()

        // assert
        let saved = try #require(dependencies.store.refuelings(of: bike.id).first)
        #expect(saved == Refueling(id: saved.id, date: day(0), odometer: 12_345, liters: 8.53, amount: 1_450, station: "ENEOS"))
    }

    @Test(arguments: [8.29, 1.15, 8.53]) func 小数第2位までの給油量はそのまま保存する(_ liters: Double) throws {
        // arrange
        let dependencies = try dependencies()
        let state = RefuelingFormViewState(dependencies, of: bike.id)
        state.draft.odometer = 100
        state.draft.liters = liters

        // act
        state.autosave.save()

        // assert
        #expect(dependencies.store.refuelings(of: bike.id).map(\.liters) == [liters])
    }

    @Test func 油種は前回と同じものを入れておく() throws {
        // arrange
        let dependencies = try dependencies()
        try dependencies.store.save(Refueling(date: day(-20), odometer: 100, liters: 5, fuelType: .regular), of: bike.id)
        try dependencies.store.save(Refueling(date: day(-10), odometer: 200, liters: 5, fuelType: .premium), of: bike.id)

        // act
        let state = RefuelingFormViewState(dependencies, of: bike.id)

        // assert
        #expect(state.draft.fuelType == .premium)
    }

    @Test func 編集すると同じ記録を書き換える() throws {
        // arrange
        let dependencies = try dependencies()
        let refueling = Refueling(date: day(-10), odometer: 1_000, liters: 5, fuelType: .regular, amount: 900, station: "出光", coordinate: here)
        try dependencies.store.save(refueling, of: bike.id)
        let state = RefuelingFormViewState(dependencies, editing: refueling.id, of: bike.id)
        state.draft.liters = 5.5

        // act
        state.autosave.save()

        // assert
        var expected = refueling
        expected.liters = 5.5
        #expect(dependencies.store.refuelings(of: bike.id) == [expected])
    }

    // MARK: 走行距離の目安

    @Test func 記録がなければ直近の走行距離を出さない() throws {
        // act
        let state = RefuelingFormViewState(try dependencies(), of: bike.id)

        // assert
        #expect(state.latest == nil)
    }

    @Test(arguments: [(0, 1_500), (-5, 1_500), (-6, 1_300), (-30, nil)] as [(Int, Int?)])
    func 選んだ日付までで最も新しい走行距離を全種類の記録から探す(_ number: Int, _ expected: Int?) throws {
        // arrange
        let dependencies = try dependencies()
        try dependencies.store.save(Refueling(date: day(-20), odometer: 1_000, liters: 5), of: bike.id)
        try dependencies.store.save(Inspection(kind: .oneYear, date: day(-10), odometer: 1_300), of: bike.id)
        try dependencies.store.save(Maintenance(date: day(-5), title: "オイル交換", odometer: 1_500), of: bike.id)
        try dependencies.store.save(Maintenance(date: day(-1), title: "自動車税"), of: bike.id)
        let state = RefuelingFormViewState(dependencies, of: bike.id)

        // act
        state.draft.date = day(number)

        // assert
        #expect(state.latest?.odometer == expected)
    }

    @Test func 直している給油そのものは直近の走行距離にしない() throws {
        // act
        let state = try editing(in: dependencies())

        // assert
        #expect(state.latest?.odometer == 1_000)
    }

    // MARK: 打ち間違いに気づく

    @Test func 給油量を入れるまで距離と燃費を出さない() throws {
        // arrange
        let dependencies = try dependencies()
        try dependencies.store.save(Refueling(date: day(-10), odometer: 1_000, liters: 5), of: bike.id)
        let state = RefuelingFormViewState(dependencies, of: bike.id)

        // act
        state.draft.odometer = 1_240

        // assert
        #expect(state.result == nil)
    }

    @Test func 入力しながら距離と燃費を確かめられる() throws {
        // arrange
        let dependencies = try dependencies()
        try dependencies.store.save(Refueling(date: day(-10), odometer: 1_000, liters: 5), of: bike.id)
        let state = RefuelingFormViewState(dependencies, of: bike.id)

        // act
        state.draft.odometer = 1_240
        state.draft.liters = 6

        // assert
        #expect(state.result?.distance == 240)
        #expect(state.result?.kilometersPerLiter == 40)
        #expect(state.conflict == nil)
    }

    @Test func 前の給油より小さい走行距離は食い違いとして知らせる() throws {
        // arrange
        let dependencies = try dependencies()
        try dependencies.store.save(Refueling(date: day(-10), odometer: 1_000, liters: 5), of: bike.id)
        let state = RefuelingFormViewState(dependencies, of: bike.id)

        // act
        state.draft.odometer = 900
        state.draft.liters = 6

        // assert
        #expect(state.result == nil)
        #expect(state.conflict?.odometer == 1_000)
    }

    @Test func 編集中の燃費は直した走行距離で計算する() throws {
        // arrange
        let state = try editing(in: dependencies())

        // act
        state.draft.odometer = 1_250

        // assert
        #expect(state.result?.distance == 250)
    }

    @Test func 保存した給油の燃費を出す() throws {
        // act
        let state = try editing(in: dependencies())

        // assert
        #expect(state.result?.kilometersPerLiter == 40)
        #expect(state.conflict == nil)
    }

    @Test func あとから付けた記録との食い違いも知らせる() throws {
        // arrange
        let dependencies = try dependencies()
        let state = try editing(in: dependencies)

        // act
        try dependencies.store.save(Maintenance(date: day(-1), title: "洗車", odometer: 1_100), of: bike.id)

        // assert
        #expect(state.conflict?.odometer == 1_100)
    }

    // MARK: スタンド

    @Test func 近くのスタンドの名前と現在地が入る() async throws {
        // arrange
        let state = RefuelingFormViewState(try dependencies(stations: near), of: bike.id)

        // act
        await state.findStations()

        // assert
        #expect(state.draft.station == "ENEOS")
        #expect(state.draft.coordinate == here)
        #expect(state.stations == near)
        #expect(state.search == .idle)
        #expect(!state.autosave.isEdited)
    }

    @Test func 見つけた現在地を一緒に保存する() async throws {
        // arrange
        let dependencies = try dependencies(stations: near)
        let state = RefuelingFormViewState(dependencies, of: bike.id)
        await state.findStations()

        // act
        let saved = try save(state, in: dependencies)

        // assert
        #expect(saved.coordinate == here)
    }

    @Test func 離れたスタンドは候補に出すだけにする() async throws {
        // arrange
        let state = RefuelingFormViewState(try dependencies(stations: [Station(id: "a", name: "ENEOS", distance: 180)]), of: bike.id)

        // act
        await state.findStations()

        // assert
        #expect(state.draft.station.isEmpty)
        #expect(state.stations.count == 1)
    }

    @Test func 誤差が百メートルより大きい現在地は使わない() async throws {
        // arrange
        let dependencies = try dependencies(locator: FakeLocator(values: [Location(coordinate: here, accuracy: 101)]), stations: near)
        let state = RefuelingFormViewState(dependencies, of: bike.id)

        // act
        await state.findStations()

        // assert
        #expect(state.draft.station.isEmpty)
        #expect(state.stations.isEmpty)
        #expect(state.search == .failed)
        #expect(state.draft.coordinate == nil)
    }

    @Test func より正確な現在地が取れたら置き換える() async throws {
        // arrange
        let rough = Location(coordinate: Coordinate(latitude: 35.7, longitude: 139.2), accuracy: 90)
        let dependencies = try dependencies(locator: FakeLocator(values: [rough, Location(coordinate: here, accuracy: 10)]), stations: near)
        let state = RefuelingFormViewState(dependencies, of: bike.id)

        // act
        await state.findStations()

        // assert
        #expect(state.draft.station == "ENEOS")
        #expect(state.draft.coordinate == here)
    }

    @Test func 先に入力した店の名前は書き換えない() async throws {
        // arrange
        let state = RefuelingFormViewState(try dependencies(stations: near), of: bike.id)
        state.draft.station = "農協"

        // act
        await state.findStations()

        // assert
        #expect(state.draft.station == "農協")
    }

    @Test func 日付を今日以外に変えると自動で入れたスタンドと座標を消す() async throws {
        // arrange
        let dependencies = try dependencies(stations: near)
        let state = RefuelingFormViewState(dependencies, of: bike.id)
        await state.findStations()

        // act
        state.draft.date = day(-1)

        // assert
        #expect(state.draft.station.isEmpty)
        #expect(state.draft.coordinate == nil)
    }

    @Test func 日付を今日に戻すと自動で入れたスタンドも戻る() async throws {
        // arrange
        let state = RefuelingFormViewState(try dependencies(stations: near), of: bike.id)
        await state.findStations()
        state.draft.date = day(-1)

        // act
        state.draft.date = day(0)

        // assert
        #expect(state.draft.station == "ENEOS")
    }

    @Test func 日付を変えたあとに現在地が届いても使わない() async throws {
        // arrange
        let dependencies = try dependencies(stations: near)
        let state = RefuelingFormViewState(dependencies, of: bike.id)
        state.draft.date = day(-1)

        // act
        await state.findStations()

        // assert
        #expect(state.draft.station.isEmpty)
        #expect(state.draft.coordinate == nil)
    }

    @Test func 日付を変えても自分で入力した店の名前は残る() async throws {
        // arrange
        let state = RefuelingFormViewState(try dependencies(stations: near), of: bike.id)
        await state.findStations()
        state.draft.station = "農協"

        // act
        state.draft.date = day(-1)

        // assert
        #expect(state.draft.station == "農協")
    }

    @Test func 自分で消した店の名前は入れ直さない() async throws {
        // arrange
        let state = RefuelingFormViewState(try dependencies(stations: near), of: bike.id)
        await state.findStations()
        state.draft.station = ""
        state.draft.date = day(-1)

        // act
        state.draft.date = day(0)

        // assert
        #expect(state.draft.station.isEmpty)
    }

    @Test(arguments: [(LocatorFailure.denied, RefuelingFormViewState.Search.denied), (.approximate, .approximate)])
    func 位置情報が許可されていなければ理由を分けて知らせる(_ failure: LocatorFailure, _ search: RefuelingFormViewState.Search) async throws {
        // arrange
        let state = RefuelingFormViewState(try dependencies(locator: FakeLocator(values: [], failure: failure)), of: bike.id)

        // act
        await state.findStations()

        // assert
        #expect(state.search == search)
    }

    @Test(arguments: [LocatorFailure.denied, .approximate]) func 位置情報が許可されていなくても保存できる(_ failure: LocatorFailure) async throws {
        // arrange
        let dependencies = try dependencies(locator: FakeLocator(values: [], failure: failure))
        let state = RefuelingFormViewState(dependencies, of: bike.id)
        await state.findStations()

        // act
        let saved = try save(state, in: dependencies)

        // assert
        #expect(saved.coordinate == nil)
    }

    @Test func スタンドを探せなくても現在地は残る() async throws {
        // arrange
        let dependencies = try Dependencies.test(stationFinder: FakeStationFinder(result: .failure(CocoaError(.featureUnsupported))))
        try dependencies.store.save(bike)
        let state = RefuelingFormViewState(dependencies, of: bike.id)

        // act
        await state.findStations()

        // assert
        #expect(state.search == .failed)
        #expect(state.draft.coordinate == here)
    }

    // MARK: 記録した場所

    @Test func 記録した場所を消すと変更ありになる() throws {
        // arrange
        let dependencies = try dependencies()
        let refueling = Refueling(date: day(0), odometer: 1_000, liters: 5, coordinate: here)
        try dependencies.store.save(refueling, of: bike.id)
        let state = RefuelingFormViewState(dependencies, editing: refueling.id, of: bike.id)

        // act
        state.draft.coordinate = nil

        // assert
        #expect(state.autosave.isEdited)
    }

    @Test func 編集で記録した場所を消せる() throws {
        // arrange
        let dependencies = try dependencies()
        let refueling = Refueling(date: day(0), odometer: 1_000, liters: 5, coordinate: here)
        try dependencies.store.save(refueling, of: bike.id)
        let state = RefuelingFormViewState(dependencies, editing: refueling.id, of: bike.id)
        state.draft.coordinate = nil

        // act
        state.autosave.save()

        // assert
        #expect(dependencies.store.refueling(refueling.id)?.coordinate == nil)
    }

    @Test func 編集では現在地を使わずに記録した座標の近くを探す() async throws {
        // arrange
        let dependencies = try dependencies(locator: FakeLocator(values: [], failure: LocatorFailure.denied), stations: near)
        let refueling = Refueling(date: day(-10), odometer: 1_000, liters: 5, station: "農協", coordinate: Coordinate(latitude: 35, longitude: 139))
        try dependencies.store.save(refueling, of: bike.id)
        let state = RefuelingFormViewState(dependencies, editing: refueling.id, of: bike.id)

        // act
        await state.findStations()

        // assert
        #expect(state.stations == near)
        #expect(state.search == .idle)
    }

    @Test func 編集で日付を変えても記録した店の名前と座標は変えない() async throws {
        // arrange
        let dependencies = try dependencies(locator: FakeLocator(values: [], failure: LocatorFailure.denied), stations: near)
        let refueling = Refueling(date: day(-10), odometer: 1_000, liters: 5, station: "農協", coordinate: Coordinate(latitude: 35, longitude: 139))
        try dependencies.store.save(refueling, of: bike.id)
        let state = RefuelingFormViewState(dependencies, editing: refueling.id, of: bike.id)
        await state.findStations()
        state.draft.date = day(-9)

        // act
        state.autosave.save()

        // assert
        var expected = refueling
        expected.date = day(-9)
        #expect(dependencies.store.refuelings(of: bike.id) == [expected])
    }
}
