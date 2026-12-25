import Foundation
import Observation
import Testing
@testable import MaintenanceLog

@Suite struct HomeViewStateTests {
    private let dependencies: Dependencies
    private let bike = Vehicle(name: "CB150R")
    private let bicycle = Vehicle(name: "自転車", kind: .bicycle)

    init() throws { dependencies = try .test() }

    @Test func 乗り物がなければ登録から始める() {
        let state = HomeViewState(dependencies)
        #expect(state.content == .registration)
        #expect(state.vehicle == nil)
        #expect(state.years.isEmpty)
    }

    @Test func 選んだ乗り物を覚えている() throws {
        let dependencies = try Dependencies.test(defaults: .empty())
        try dependencies.store.save(bike)
        try dependencies.store.save(bicycle)
        let state = HomeViewState(dependencies)
        #expect(state.vehicle == bike)
        state.selection = bicycle.id
        #expect(state.vehicle == bicycle)
        #expect(HomeViewState(dependencies).vehicle == bicycle)
    }

    @Test func 選んだ乗り物を消すとほかの乗り物に変わる() throws {
        try dependencies.store.save(bike)
        try dependencies.store.save(bicycle)
        let state = HomeViewState(dependencies)
        state.selection = bicycle.id
        try dependencies.store.deleteVehicle(bicycle.id)
        #expect(state.vehicle == bike)
    }

    @Test func 入力中に最後の乗り物が消えても次の乗り物で古い入力画面を開かない() throws {
        try dependencies.store.save(bike)
        let state = HomeViewState(dependencies)
        state.add(.refueling)
        try dependencies.store.deleteVehicle(bike.id)
        let registration = state.registration()
        registration.draft.name = "自転車"
        registration.draft.kind = .bicycle
        try registration.save()
        #expect(state.vehicle?.name == "自転車")
        #expect(state.recordForm == nil)
    }

    @Test func 途中の法定点検があれば続きを開く() throws {
        try dependencies.store.save(bike)
        let state = HomeViewState(dependencies)
        try dependencies.store.save(Inspection(kind: .oneYear, date: day(-1), isCompleted: true), of: bike.id)
        #expect(state.unfinishedInspection == nil)

        let unfinished = Inspection(kind: .twoYear, date: day(0), odometer: 12_000)
        try dependencies.store.save(unfinished, of: bike.id)
        #expect(state.unfinishedInspection == unfinished)
        state.resume(unfinished)
        guard case .inspection(let form) = state.recordForm else { Issue.record("点検の入力画面が開かない"); return }
        #expect(form.inspection == unfinished)
    }

    @Test func 記録を年ごとに新しい順で並べ燃費を付ける() throws {
        try dependencies.store.save(bike)
        let first = Refueling(date: day(-357), odometer: 1_000, liters: 5)
        let second = Refueling(date: day(-2), odometer: 1_200, liters: 5)
        let oil = Maintenance(date: day(-1), title: "オイル交換")
        try dependencies.store.save(first, of: bike.id)
        try dependencies.store.save(second, of: bike.id)
        try dependencies.store.save(oil, of: bike.id)

        let years = HomeViewState(dependencies).years
        #expect(years.map(\.id) == [2026, 2025])
        #expect(years.map { $0.rows.map(\.record) } == [[.maintenance(oil), .refueling(second)], [.refueling(first)]])
        #expect(years.flatMap(\.rows).map(\.kilometersPerLiter) == [nil, 40, nil])
    }

    @Test func 同じ年の記録は月が違っても一つにまとめる() throws {
        try dependencies.store.save(bike)
        try dependencies.store.save(Maintenance(date: day(-1), title: "洗車"), of: bike.id)
        try dependencies.store.save(Maintenance(date: day(-356), title: "オイル交換"), of: bike.id)
        #expect(HomeViewState(dependencies).years.map(\.rows.count) == [2])
    }

    @Test func もう一度試すと画面が読み直す() async {
        let state = HomeViewState(dependencies)
        await confirmation { confirm in
            withObservationTracking { _ = state.content } onChange: { confirm() }
            state.retry()
        }
    }
}
