import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct VehicleInfoTests {
    private let dependencies: Dependencies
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

    // MARK: 登録と編集

    @Test func 名前と種類を決めるまで登録できない() {
        let form = HomeViewState(dependencies).registration()
        #expect(!form.canSave && !form.isEdited)
        form.draft.name = "CB150R"
        #expect(!form.canSave && form.isEdited)
        form.draft.kind = .motorcycle
        #expect(form.canSave)
    }

    @Test func 登録するとその乗り物に切り替わる() throws {
        try store.save(Vehicle(name: "自転車", kind: .bicycle))
        #expect(try register(.motorcycle).name == "CB150R")
    }

    @Test(arguments: [(VehicleKind.motorcycle, 3), (.bicycle, 2)]) func 登録すると覚え書きの項目が空欄で並ぶ(_ kind: VehicleKind, _ count: Int) throws {
        let specs = store.specs(of: try register(kind).id)
        #expect(specs.count == count)
        #expect(specs.allSatisfy { !$0.name.isEmpty && $0.value.isEmpty })
    }

    @Test func 編集しても覚え書きと番号はそのまま残る() throws {
        var bike = try register(.motorcycle)
        bike.frameNumber = "KC40-1000000"
        try store.save(bike)
        try store.save([Spec(name: "空気圧", value: "200")], of: bike.id, replacing: store.specs(of: bike.id))
        let form = VehicleFormViewState(dependencies, editing: bike)
        #expect(!form.isEdited)
        form.draft.kind = .moped
        try form.save()

        bike.kind = .moped
        #expect(try store.vehicles == [bike])
        #expect(store.specs(of: bike.id).map(\.name) == ["空気圧"])
    }

    // MARK: 覚え書き

    @Test func 覚え書きを足して並べ替えて消せる() throws {
        let bike = try register(.motorcycle)
        let form = SpecsFormViewState(dependencies, of: bike.id)
        #expect(!form.isEdited)
        form.add()
        #expect(!form.isEdited)
        form.draft[3].value = "NGK CPR8EA-9"
        #expect(form.isEdited && !form.canSave)
        form.draft[3].name = "プラグ"
        form.draft.remove(at: 0)
        form.draft.swapAt(0, 2)
        try form.save()
        #expect(store.specs(of: bike.id) == form.draft)
        #expect(store.specs(of: bike.id).first?.name == "プラグ")
    }

    // MARK: 次回の時期

    @Test func 時期が来たものを先に出す() throws {
        let bike = try register(.motorcycle)
        try store.save(Maintenance(date: day(-100), title: "タイヤ交換", odometer: 10_000, interval: ServiceInterval(distance: 12_000)), of: bike.id)
        try store.save(Maintenance(date: day(-100), title: "オイル交換", odometer: 10_000, interval: ServiceInterval(distance: 3_000, months: 6)), of: bike.id)
        try store.save(Inspection(kind: .oneYear, date: day(-380), isCompleted: true), of: bike.id)
        let state = VehicleInfoViewState(dependencies, of: bike.id)
        #expect(state.services.map(\.next.subject) == [.inspection(.twoYear), .maintenance(title: "オイル交換"), .maintenance(title: "タイヤ交換")])
        #expect(state.services.map(\.isDue) == [true, false, false])

        try store.save(Refueling(date: day(-1), odometer: 13_000, liters: 5), of: bike.id)
        #expect(state.odometer == 13_000)
        #expect(state.services.map(\.isDue) == [true, true, false])
    }

    @Test func いまの走行距離は全種類のうちいちばん新しい日の値() throws {
        let bike = try register(.motorcycle)
        #expect(VehicleInfoViewState(dependencies, of: bike.id).odometer == nil)
        try store.save(Refueling(date: day(-9), odometer: 50_000, liters: 5), of: bike.id)
        try store.save(Maintenance(date: day(-1), title: "メーター交換", odometer: 0), of: bike.id)
        #expect(VehicleInfoViewState(dependencies, of: bike.id).odometer == 0)
    }

    @Test func 同じ日に複数の記録があれば走行距離は大きいほうを使う() throws {
        let bike = try register(.motorcycle)
        try store.save(Refueling(date: day(0).addingTimeInterval(-3_600), odometer: 12_010, liters: 5), of: bike.id)
        try store.save(Inspection(kind: .oneYear, date: day(0), odometer: 12_000), of: bike.id)
        #expect(VehicleInfoViewState(dependencies, of: bike.id).odometer == 12_010)
    }

    @Test func 開いたまま日が変わると時期が来る() throws {
        var now = day(0)
        let dependencies = Dependencies(store: store, locator: FakeLocator(), stationFinder: FakeStationFinder(), defaults: nil, now: { now })
        let bike = try register(.motorcycle)
        let last = try #require(Calendar.gregorian.date(byAdding: .month, value: -6, to: day(1)))
        try store.save(Maintenance(date: last, title: "オイル交換", interval: ServiceInterval(months: 6)), of: bike.id)
        let state = VehicleInfoViewState(dependencies, of: bike.id)
        #expect(state.services.map(\.isDue) == [false])
        now = day(1)
        state.updateToday()
        #expect(state.services.map(\.isDue) == [true])
    }

    @Test func 法定点検の対象でない種類では次の点検を出さない() throws {
        let bike = try register(.moped)
        try store.save(Inspection(kind: .oneYear, date: day(-380), isCompleted: true), of: bike.id)
        #expect(VehicleInfoViewState(dependencies, of: bike.id).services.isEmpty)
    }

    // MARK: 削除

    @Test func 消すと一覧に戻り残りの乗り物に切り替わる() throws {
        let bicycle = Vehicle(name: "自転車", kind: .bicycle)
        try store.save(bicycle)
        let bike = try register(.motorcycle)
        try store.save(Refueling(date: day(-1), odometer: 13_000, liters: 5), of: bike.id)
        #expect(VehicleInfoViewState(dependencies, of: bike.id).contents == .init(records: 1, hasInspectionRecord: false))

        let home = HomeViewState(dependencies)
        home.selection = bike.id
        home.path = [.vehicleInfo(bike.id)]
        try home.deleteVehicle(bike.id)
        #expect(home.vehicle == bicycle)
        #expect(home.path.isEmpty)
        try home.deleteVehicle(bicycle.id)
        #expect(home.content == .registration)
    }
}
