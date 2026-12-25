import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct MaintenanceFormViewStateTests {
    private let dependencies: Dependencies
    private let bike = Vehicle(name: "CB150R")

    init() throws {
        dependencies = try .test()
        try dependencies.store.save(bike)
    }

    private func newForm() -> MaintenanceFormViewState { MaintenanceFormViewState(dependencies, of: bike.id) }

    private func save(_ maintenances: Maintenance...) throws {
        for maintenance in maintenances { try dependencies.store.save(maintenance, of: bike.id) }
    }

    // MARK: 保存

    @Test(arguments: ["", " \n"]) func タイトルが空なら保存できない(_ title: String) {
        // arrange
        let state = newForm()

        // act
        state.draft.title = title

        // assert
        #expect(state.autosave.value == nil)
    }

    @Test func タイトルがあれば前後の空白を除いて保存する() throws {
        // arrange
        let state = newForm()
        state.draft.title = " 自動車税 "

        // act
        state.autosave.save()

        // assert
        let saved = try #require(dependencies.store.maintenances(of: bike.id).first)
        #expect(saved == Maintenance(id: saved.id, date: day(0), title: "自動車税"))
    }

    @Test(arguments: [
        Maintenance(date: day(0), title: "オイル交換", amount: -1),
        Maintenance(date: day(0), title: "オイル交換", interval: ServiceInterval(months: 0)),
        Maintenance(date: day(0), title: "オイル交換", odometer: 1_000, interval: ServiceInterval(distance: 0)),
        Maintenance(date: day(0), title: "オイル交換", odometer: -1),
        Maintenance(date: day(0), title: "オイル交換", odometer: .max),
    ]) func 正しくない数では保存できない(_ maintenance: Maintenance) {
        // arrange
        let state = newForm()

        // act
        state.draft = maintenance

        // assert
        #expect(state.autosave.value == nil)
    }

    @Test(arguments: [
        Maintenance(date: day(0), title: "オイル交換", amount: 0),
        Maintenance(date: day(0), title: "オイル交換", odometer: 1_000, interval: ServiceInterval(distance: 3_000)),
    ]) func 正しい数なら保存できる(_ maintenance: Maintenance) {
        // arrange
        let state = newForm()

        // act
        state.draft = maintenance

        // assert
        #expect(state.autosave.value == maintenance)
    }

    @Test(arguments: [("", false), ("10W-30", true)]) func 変えたかどうかが分かる(_ memo: String, _ expected: Bool) {
        // arrange
        let state = newForm()
        state.draft.memo = "10W-40"

        // act
        state.draft.memo = memo

        // assert
        #expect(state.autosave.isEdited == expected)
    }

    @Test func 新しい記録は開いただけでは変更なしとみなす() {
        // act
        let state = newForm()

        // assert
        #expect(!state.autosave.isEdited)
    }

    // MARK: 編集

    @Test func 編集すると同じ記録を書き換える() throws {
        // arrange
        let oil = Maintenance(date: day(-10), title: "オイル交換", odometer: 1_000, memo: "10W-30", amount: 3_000, interval: ServiceInterval(months: 6))
        try save(oil)
        let state = MaintenanceFormViewState(dependencies, editing: oil.id, of: bike.id)
        state.draft.amount = 3_400

        // act
        state.autosave.save()

        // assert
        var expected = oil
        expected.amount = 3_400
        #expect(dependencies.store.maintenances(of: bike.id) == [expected])
    }

    @Test func 編集でタイトルを変えても目安は変えない() throws {
        // arrange
        let tire = Maintenance(date: day(-10), title: "タイヤ交換", interval: ServiceInterval(months: 24))
        try save(Maintenance(date: day(-20), title: "オイル交換", interval: ServiceInterval(months: 6)), tire)
        let state = MaintenanceFormViewState(dependencies, editing: tire.id, of: bike.id)

        // act
        state.draft.title = "オイル交換"

        // assert
        #expect(state.draft.interval.months == 24)
    }

    // MARK: 走行距離

    @Test func 期間の目安だけなら走行距離はいらない() {
        // arrange
        let state = newForm()
        state.draft.title = "オイル交換"

        // act
        state.draft.interval.months = 6

        // assert
        #expect(!state.needsOdometer)
        #expect(state.autosave.value != nil)
    }

    @Test func 距離の目安を入れたら走行距離も必要になる() {
        // arrange
        let state = newForm()
        state.draft.title = "オイル交換"

        // act
        state.draft.interval.distance = 3_000

        // assert
        #expect(state.needsOdometer)
        #expect(state.autosave.value == nil)
    }

    @Test func 走行距離の食い違いを保存する前に知らせる() throws {
        // arrange
        try save(Maintenance(date: day(-9), title: "洗車", odometer: 1_000))
        let state = newForm()

        // act
        state.draft.odometer = 900

        // assert
        #expect(state.conflict?.odometer == 1_000)
    }

    @Test func 編集している記録そのものとは走行距離を比べない() throws {
        // arrange
        let oil = Maintenance(date: day(-10), title: "オイル交換", odometer: 1_000)
        try save(oil)

        // act
        let state = MaintenanceFormViewState(dependencies, editing: oil.id, of: bike.id)

        // assert
        #expect(state.conflict == nil)
    }

    // MARK: 過去のタイトル

    @Test(arguments: [("", ["自動車税", "オイル交換", "タイヤ交換"]), ("交換", ["オイル交換", "タイヤ交換"]), ("オイル交換", [])])
    func 入力した文字を含む過去のタイトルを最近使った順に重複なしで出す(_ title: String, _ expected: [String]) throws {
        // arrange
        try save(
            Maintenance(date: day(-30), title: "オイル交換"), Maintenance(date: day(-20), title: "タイヤ交換"),
            Maintenance(date: day(-10), title: "オイル交換"), Maintenance(date: day(-5), title: "自動車税")
        )
        let state = newForm()

        // act
        state.draft.title = title

        // assert
        #expect(state.suggestions == expected)
    }

    @Test func ひらがなで入力中でもカタカナのタイトルが見つかる() throws {
        // arrange
        try save(Maintenance(date: day(-30), title: "オイル交換"))
        let state = newForm()

        // act
        state.draft.title = "おいる"

        // assert
        #expect(state.suggestions == ["オイル交換"])
    }

    // MARK: 前回の目安

    @Test(arguments: [("オイル", ServiceInterval()), ("オイル交換", ServiceInterval(distance: 3_000, months: 6))])
    func タイトルが過去と同じになったら前回の目安を入れる(_ title: String, _ expected: ServiceInterval) throws {
        // arrange
        try save(
            Maintenance(date: day(-300), title: "オイル交換", odometer: 1_000, interval: ServiceInterval(distance: 5_000)),
            Maintenance(date: day(-100), title: "オイル交換", odometer: 4_000, interval: ServiceInterval(distance: 3_000, months: 6))
        )
        let state = newForm()

        // act
        state.draft.title = title

        // assert
        #expect(state.draft.interval == expected)
    }

    @Test func タイトルが過去と違うものになったら入れた目安を消す() throws {
        // arrange
        try save(Maintenance(date: day(-100), title: "オイル交換", interval: ServiceInterval(months: 6)))
        let state = newForm()
        state.draft.title = "オイル交換"

        // act
        state.draft.title = "オイル交換と洗車"

        // assert
        #expect(state.draft.interval == ServiceInterval())
    }

    @Test func 自分で入れた目安は書き換えない() throws {
        // arrange
        try save(Maintenance(date: day(-100), title: "オイル交換", interval: ServiceInterval(months: 6)))
        let state = newForm()
        state.draft.interval.months = 12

        // act
        state.draft.title = "オイル交換"

        // assert
        #expect(state.draft.interval == ServiceInterval(months: 12))
    }

    @Test func 自分で消した目安は入れ直さない() throws {
        // arrange
        try save(Maintenance(date: day(-100), title: "オイル交換", interval: ServiceInterval(months: 6)))
        let state = newForm()
        state.draft.title = "オイル交換"
        state.draft.interval.months = nil

        // act
        state.draft.title = "オイル交換 "

        // assert
        #expect(state.draft.interval == ServiceInterval())
    }
}
