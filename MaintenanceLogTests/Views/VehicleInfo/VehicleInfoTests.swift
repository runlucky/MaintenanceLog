import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct VehicleInfoTests {
    private let dependencies: Dependencies
    private let photos = [1, 2].map { MaintenanceLog.Attachment(kind: .photo, fileName: "写真.heic", newData: Data([$0])) }
    private var store: RecordStore { dependencies.store }

    init() throws { dependencies = try .test() }

    private func register(_ kind: VehicleKind) throws -> Vehicle {
        let home = HomeViewState(dependencies)
        home.addVehicle()
        let form = try #require(home.vehicleForm)
        form.draft.name = " CB150R "
        form.draft.kind = kind
        try form.save()
        return try #require(home.vehicle)
    }

    /// 時期が来た法定点検と、時期が来ていない定期交換を2つ付ける
    private func saveServices(of bike: Vehicle) throws {
        try store.save(Maintenance(date: day(-100), title: "タイヤ交換", odometer: 10_000, interval: ServiceInterval(distance: 12_000)), of: bike.id)
        try store.save(Maintenance(date: day(-100), title: "オイル交換", odometer: 10_000, interval: ServiceInterval(distance: 3_000, months: 6)), of: bike.id)
        try store.save(Inspection(kind: .oneYear, date: day(-380), isCompleted: true), of: bike.id)
    }

    /// 明日で6か月たつオイル交換を付ける
    private func saveOilDueTomorrow(of bike: Vehicle) throws {
        let last = try #require(Calendar.gregorian.date(byAdding: .month, value: -6, to: day(1)))
        try store.save(Maintenance(date: last, title: "オイル交換", interval: ServiceInterval(months: 6)), of: bike.id)
    }

    // MARK: 登録

    @Test func 何も入れていなければ登録できない() {
        // act
        let form = HomeViewState(dependencies).registration()

        // assert
        #expect(!form.canSave && !form.isEdited)
    }

    @Test func 名前だけでは登録できない() {
        // arrange
        let form = HomeViewState(dependencies).registration()

        // act
        form.draft.name = "CB150R"

        // assert
        #expect(!form.canSave && form.isEdited)
    }

    @Test func 名前と種類を決めると登録できる() {
        // arrange
        let form = HomeViewState(dependencies).registration()

        // act
        form.draft.name = "CB150R"
        form.draft.kind = .motorcycle

        // assert
        #expect(form.canSave)
    }

    @Test func 登録するとその乗り物に切り替わる() throws {
        // arrange
        try store.save(Vehicle(name: "自転車", kind: .bicycle))

        // act
        let vehicle = try register(.motorcycle)

        // assert
        #expect(vehicle.name == "CB150R")
    }

    @Test(arguments: [(VehicleKind.motorcycle, 3), (.bicycle, 2)]) func 登録すると覚え書きの項目が空欄で並ぶ(_ kind: VehicleKind, _ count: Int) throws {
        // act
        let vehicle = try register(kind)

        // assert
        let specs = store.specs(of: vehicle.id)
        #expect(specs.count == count)
        #expect(specs.allSatisfy { !$0.name.isEmpty && $0.value.isEmpty })
    }

    // MARK: 設定

    @Test func 設定を変えても覚え書きと番号はそのまま残る() throws {
        // arrange
        var bike = try register(.motorcycle)
        bike.frameNumber = "KC40-1000000"
        try store.save(bike)
        try store.save([Spec(name: "空気圧", value: "200")], of: bike.id, replacing: store.specs(of: bike.id))
        let settings = VehicleInfoViewState(dependencies, of: bike.id).settings
        settings.draft.kind = .moped

        // act
        settings.save()

        // assert
        bike.kind = .moped
        #expect(try store.vehicles == [bike])
        #expect(store.specs(of: bike.id).map(\.name) == ["空気圧"])
    }

    @Test func 名前を空にしても前の名前が残る() throws {
        // arrange
        let bike = try register(.motorcycle)
        let settings = VehicleInfoViewState(dependencies, of: bike.id).settings
        settings.draft.name = " "

        // act
        settings.save()

        // assert
        #expect(settings.value == nil)
        #expect(try store.vehicles == [bike])
    }

    @Test func 写真を選べる() throws {
        // arrange
        let bike = try register(.motorcycle)
        let settings = VehicleInfoViewState(dependencies, of: bike.id).settings
        settings.draft.photo = photos[0]

        // act
        settings.save()

        // assert
        #expect(store.vehicle(bike.id)?.photo?.id == photos[0].id)
    }

    @Test func 写真を選び直すと前の写真は消える() throws {
        // arrange
        let bike = try register(.motorcycle)
        let settings = VehicleInfoViewState(dependencies, of: bike.id).settings
        settings.draft.photo = photos[0]
        settings.save()
        settings.draft.photo = photos[1]

        // act
        settings.save()

        // assert
        #expect(store.vehicle(bike.id)?.photo?.id == photos[1].id)
        #expect(store.data(of: photos[0].stored) == nil)
    }

    @Test func 写真を外せる() throws {
        // arrange
        let bike = try register(.motorcycle)
        let settings = VehicleInfoViewState(dependencies, of: bike.id).settings
        settings.draft.photo = photos[0]
        settings.save()
        settings.draft.photo = nil

        // act
        settings.save()

        // assert
        #expect(store.vehicle(bike.id) == bike)
    }

    // MARK: 覚え書き

    @Test func 足しただけの空の行は保存せず画面に残す() throws {
        // arrange
        let bike = try register(.motorcycle)
        let specs = VehicleInfoViewState(dependencies, of: bike.id).specs
        let original = specs.draft
        specs.draft.append(Spec())

        // act
        specs.save()

        // assert
        #expect(store.specs(of: bike.id) == original)
        #expect(specs.draft.count == 4)
    }

    @Test func 項目名のない覚え書きがあるあいだは保存しない() throws {
        // arrange
        let bike = try register(.motorcycle)
        let specs = VehicleInfoViewState(dependencies, of: bike.id).specs
        let original = specs.draft
        specs.draft.append(Spec(value: "NGK CPR8EA-9"))

        // act
        specs.save()

        // assert
        #expect(specs.value == nil)
        #expect(store.specs(of: bike.id) == original)
    }

    @Test func 覚え書きを足して並べ替えて消せる() throws {
        // arrange
        let bike = try register(.motorcycle)
        let specs = VehicleInfoViewState(dependencies, of: bike.id).specs
        specs.draft.append(Spec(name: "プラグ", value: "NGK CPR8EA-9"))
        specs.draft.remove(at: 0)
        specs.draft.swapAt(0, 2)

        // act
        specs.save()

        // assert
        #expect(store.specs(of: bike.id) == specs.draft)
        #expect(store.specs(of: bike.id).first?.name == "プラグ")
    }

    @Test func 直しているあいだに乗り物が消えても作り直さない() throws {
        // arrange
        let bike = try register(.motorcycle)
        let state = VehicleInfoViewState(dependencies, of: bike.id)
        state.settings.draft.name = "CB250R"
        state.specs.draft[0].value = "200"
        try store.deleteVehicle(bike.id)

        // act
        state.settings.save()
        state.specs.save()

        // assert
        #expect(try store.vehicles.isEmpty)
        #expect(!state.settings.failed && !state.specs.failed)
    }

    // MARK: 次回の時期

    @Test func 時期が来たものを先に出す() throws {
        // arrange
        let bike = try register(.motorcycle)
        try saveServices(of: bike)

        // act
        let state = VehicleInfoViewState(dependencies, of: bike.id)

        // assert
        #expect(state.services.map(\.next.subject) == [.inspection(.twoYear), .maintenance(title: "オイル交換"), .maintenance(title: "タイヤ交換")])
        #expect(state.services.map(\.isDue) == [true, false, false])
    }

    @Test func 走行距離が目安に達すると時期が来る() throws {
        // arrange
        let bike = try register(.motorcycle)
        try saveServices(of: bike)
        let state = VehicleInfoViewState(dependencies, of: bike.id)

        // act
        try store.save(Refueling(date: day(-1), odometer: 13_000, liters: 5), of: bike.id)

        // assert
        #expect(state.odometer == 13_000)
        #expect(state.services.map(\.isDue) == [true, true, false])
    }

    @Test func 期間の目安の前日までは時期が来ない() throws {
        // arrange
        let bike = try register(.motorcycle)
        try saveOilDueTomorrow(of: bike)

        // act
        let state = VehicleInfoViewState(dependencies, of: bike.id)

        // assert
        #expect(state.services.map(\.isDue) == [false])
    }

    @Test func 開いたまま日が変わると時期が来る() throws {
        // arrange
        var now = day(0)
        let dependencies = Dependencies(store: store, locator: FakeLocator(), stationFinder: FakeStationFinder(), defaults: nil, now: { now })
        let bike = try register(.motorcycle)
        try saveOilDueTomorrow(of: bike)
        let state = VehicleInfoViewState(dependencies, of: bike.id)
        now = day(1)

        // act
        state.updateToday()

        // assert
        #expect(state.services.map(\.isDue) == [true])
    }

    @Test func 法定点検の対象でない種類では次の点検を出さない() throws {
        // arrange
        let bike = try register(.moped)
        try store.save(Inspection(kind: .oneYear, date: day(-380), isCompleted: true), of: bike.id)

        // act
        let state = VehicleInfoViewState(dependencies, of: bike.id)

        // assert
        #expect(state.services.isEmpty)
    }

    // MARK: いまの走行距離

    @Test func 記録がなければいまの走行距離を出さない() throws {
        // arrange
        let bike = try register(.motorcycle)

        // act
        let state = VehicleInfoViewState(dependencies, of: bike.id)

        // assert
        #expect(state.odometer == nil)
    }

    @Test func いまの走行距離は全種類のうちいちばん新しい日の値() throws {
        // arrange
        let bike = try register(.motorcycle)
        try store.save(Refueling(date: day(-9), odometer: 50_000, liters: 5), of: bike.id)
        try store.save(Maintenance(date: day(-1), title: "メーター交換", odometer: 0), of: bike.id)

        // act
        let state = VehicleInfoViewState(dependencies, of: bike.id)

        // assert
        #expect(state.odometer == 0)
    }

    @Test func 同じ日に複数の記録があれば走行距離は大きいほうを使う() throws {
        // arrange
        let bike = try register(.motorcycle)
        try store.save(Refueling(date: day(0), odometer: 12_010, liters: 5), of: bike.id)
        try store.save(Inspection(kind: .oneYear, date: day(0), odometer: 12_000), of: bike.id)

        // act
        let state = VehicleInfoViewState(dependencies, of: bike.id)

        // assert
        #expect(state.odometer == 12_010)
    }

    // MARK: 削除

    @Test func 消す前に記録の件数を数える() throws {
        // arrange
        let bike = try register(.motorcycle)
        try store.save(Refueling(date: day(-1), odometer: 13_000, liters: 5), of: bike.id)

        // act
        let state = VehicleInfoViewState(dependencies, of: bike.id)

        // assert
        #expect(state.contents == .init(records: 1, hasInspectionRecord: false))
    }

    @Test func 消すと一覧に戻り残りの乗り物に切り替わる() throws {
        // arrange
        let bicycle = Vehicle(name: "自転車", kind: .bicycle)
        try store.save(bicycle)
        let bike = try register(.motorcycle)
        let home = HomeViewState(dependencies)
        home.selection = bike.id
        home.path = [.vehicleInfo(bike.id)]

        // act
        try home.deleteVehicle(bike.id)

        // assert
        #expect(home.vehicle == bicycle)
        #expect(home.path.isEmpty)
    }

    @Test func 最後の乗り物を消すと登録に戻る() throws {
        // arrange
        let bike = try register(.motorcycle)
        let home = HomeViewState(dependencies)

        // act
        try home.deleteVehicle(bike.id)

        // assert
        #expect(home.content == .registration)
    }
}
