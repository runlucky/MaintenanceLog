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

    private func save(_ maintenances: Maintenance...) throws {
        for maintenance in maintenances { try dependencies.store.save(maintenance, of: bike.id) }
    }

    @Test func タイトルがあれば保存できる() throws {
        let state = MaintenanceFormViewState(dependencies, of: bike.id)
        #expect(state.autosave.value == nil)
        state.draft.title = " \n"
        #expect(state.autosave.value == nil)
        state.draft.title = " 自動車税 "
        #expect(state.autosave.value != nil)
        state.autosave.save()

        let saved = try #require(dependencies.store.maintenances(of: bike.id).first)
        #expect(saved == Maintenance(id: saved.id, date: day(0), title: "自動車税"))
    }

    @Test func 距離の目安を入れたら走行距離も必要になる() {
        let state = MaintenanceFormViewState(dependencies, of: bike.id)
        state.draft.title = "オイル交換"
        state.draft.interval.months = 6
        #expect(state.autosave.value != nil)
        #expect(!state.needsOdometer)
        state.draft.interval.distance = 3_000
        #expect(state.needsOdometer)
        #expect(state.autosave.value == nil)
        state.draft.odometer = 12_000
        #expect(state.autosave.value != nil)
    }

    @Test func 過去のタイトルを最近使った順に重複なしで出す() throws {
        try save(
            Maintenance(date: day(-30), title: "オイル交換"), Maintenance(date: day(-20), title: "タイヤ交換"),
            Maintenance(date: day(-10), title: "オイル交換"), Maintenance(date: day(-5), title: "自動車税")
        )
        let state = MaintenanceFormViewState(dependencies, of: bike.id)
        #expect(state.suggestions == ["自動車税", "オイル交換", "タイヤ交換"])
        state.draft.title = "交換"
        #expect(state.suggestions == ["オイル交換", "タイヤ交換"])
        state.draft.title = "オイル交換"
        #expect(state.suggestions.isEmpty)
    }

    @Test func ひらがなで入力中でもカタカナのタイトルが見つかる() throws {
        try save(Maintenance(date: day(-30), title: "オイル交換"))
        let state = MaintenanceFormViewState(dependencies, of: bike.id)
        state.draft.title = "おいる"
        #expect(state.suggestions == ["オイル交換"])
    }

    @Test func タイトルが過去と同じになったら前回の目安を入れる() throws {
        try save(
            Maintenance(date: day(-300), title: "オイル交換", odometer: 1_000, interval: ServiceInterval(distance: 5_000)),
            Maintenance(date: day(-100), title: "オイル交換", odometer: 4_000, interval: ServiceInterval(distance: 3_000, months: 6))
        )
        let state = MaintenanceFormViewState(dependencies, of: bike.id)
        state.draft.title = "オイル"
        #expect(state.draft.interval == ServiceInterval())
        state.draft.title = "オイル交換"
        #expect(state.draft.interval == ServiceInterval(distance: 3_000, months: 6))
        state.draft.title = "オイル交換と洗車"
        #expect(state.draft.interval == ServiceInterval())
    }

    @Test func 自分で変えた目安は書き換えない() throws {
        try save(Maintenance(date: day(-100), title: "オイル交換", interval: ServiceInterval(months: 6)))
        let state = MaintenanceFormViewState(dependencies, of: bike.id)
        state.draft.interval.months = 12
        state.draft.title = "オイル交換"
        #expect(state.draft.interval == ServiceInterval(months: 12))

        let other = MaintenanceFormViewState(dependencies, of: bike.id)
        other.draft.title = "オイル交換"
        other.draft.interval.months = nil
        other.draft.title = "オイル交換 "
        #expect(other.draft.interval == ServiceInterval())
    }

    @Test func 正しくない数では保存できない() {
        let state = MaintenanceFormViewState(dependencies, of: bike.id)
        state.draft.title = "オイル交換"
        state.draft.amount = -1
        #expect(state.autosave.value == nil)
        state.draft.amount = 0
        #expect(state.autosave.value != nil)
        state.draft.interval.months = 0
        #expect(state.autosave.value == nil)
        state.draft.interval = ServiceInterval(distance: 0)
        state.draft.odometer = 1_000
        #expect(state.autosave.value == nil)
        state.draft.interval = ServiceInterval(distance: 3_000)
        #expect(state.autosave.value != nil)
        state.draft.odometer = -1
        #expect(state.autosave.value == nil)
        state.draft.odometer = .max
        #expect(state.autosave.value == nil)
    }

    @Test func 変えたかどうかが分かる() {
        let state = MaintenanceFormViewState(dependencies, of: bike.id)
        #expect(!state.autosave.isEdited)
        state.draft.memo = "10W-30"
        #expect(state.autosave.isEdited)
        state.draft.memo = ""
        #expect(!state.autosave.isEdited)
    }

    @Test func 編集すると同じ記録を書き換える() throws {
        let oil = Maintenance(date: day(-10), title: "オイル交換", odometer: 1_000, memo: "10W-30", amount: 3_000, interval: ServiceInterval(months: 6))
        try save(oil)
        let state = MaintenanceFormViewState(dependencies, editing: oil.id, of: bike.id)
        #expect(state.conflict == nil)
        state.draft.amount = 3_400
        state.autosave.save()

        var expected = oil
        expected.amount = 3_400
        #expect(dependencies.store.maintenances(of: bike.id) == [expected])
    }

    @Test func 編集でタイトルを変えても目安は変えない() throws {
        let tire = Maintenance(date: day(-10), title: "タイヤ交換", interval: ServiceInterval(months: 24))
        try save(Maintenance(date: day(-20), title: "オイル交換", interval: ServiceInterval(months: 6)))
        try save(tire)
        let state = MaintenanceFormViewState(dependencies, editing: tire.id, of: bike.id)
        state.draft.title = "オイル交換"
        #expect(state.draft.interval.months == 24)
    }

    @Test func 走行距離の食い違いを保存する前に知らせる() throws {
        try save(Maintenance(date: day(-9), title: "洗車", odometer: 1_000))
        let state = MaintenanceFormViewState(dependencies, of: bike.id)
        state.draft.odometer = 900
        #expect(state.conflict?.odometer == 1_000)
    }
}
