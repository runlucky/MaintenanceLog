import Foundation
import Observation
import Testing
@testable import MaintenanceLog

@Suite struct HomeViewStateTests {
    private let dependencies: Dependencies
    private let bike = Vehicle(name: "CB150R")
    private let bicycle = Vehicle(name: "自転車", kind: .bicycle)

    init() throws { dependencies = try .test() }

    // MARK: 乗り物

    @Test func 乗り物がなければ登録から始める() {
        // act
        let state = HomeViewState(dependencies)

        // assert
        #expect(state.content == .registration)
        #expect(state.vehicle == nil)
        #expect(state.years.isEmpty)
    }

    @Test func 最初は先に登録した乗り物を出す() throws {
        // arrange
        try dependencies.store.save(bike)
        try dependencies.store.save(bicycle)

        // act
        let state = HomeViewState(dependencies)

        // assert
        #expect(state.vehicle == bike)
    }

    @Test func 選んだ乗り物を覚えている() throws {
        // arrange
        let dependencies = try Dependencies.test(defaults: .empty())
        try dependencies.store.save(bike)
        try dependencies.store.save(bicycle)
        let state = HomeViewState(dependencies)

        // act
        state.selection = bicycle.id

        // assert
        #expect(state.vehicle == bicycle)
        #expect(HomeViewState(dependencies).vehicle == bicycle)
    }

    @Test func 選んだ乗り物を消すとほかの乗り物に変わる() throws {
        // arrange
        try dependencies.store.save(bike)
        try dependencies.store.save(bicycle)
        let state = HomeViewState(dependencies)
        state.selection = bicycle.id

        // act
        try dependencies.store.deleteVehicle(bicycle.id)

        // assert
        #expect(state.vehicle == bike)
    }

    @Test func 入力中に最後の乗り物が消えても次の乗り物で古い入力画面を開かない() throws {
        // arrange
        try dependencies.store.save(bike)
        let state = HomeViewState(dependencies)
        state.add(.refueling)
        try dependencies.store.deleteVehicle(bike.id)
        let registration = state.registration()
        registration.draft.name = "自転車"
        registration.draft.kind = .bicycle

        // act
        try registration.save()

        // assert
        #expect(state.vehicle?.name == "自転車")
        #expect(state.recordForm == nil)
    }

    // MARK: 途中の法定点検

    @Test func 完了した法定点検は途中とみなさない() throws {
        // arrange
        try dependencies.store.save(bike)
        try dependencies.store.save(Inspection(kind: .oneYear, date: day(-1), isCompleted: true), of: bike.id)

        // act
        let state = HomeViewState(dependencies)

        // assert
        #expect(state.unfinishedInspection == nil)
    }

    @Test func 途中の法定点検を見つける() throws {
        // arrange
        let unfinished = Inspection(kind: .twoYear, date: day(0), odometer: 12_000)
        try dependencies.store.save(bike)
        try dependencies.store.save(Inspection(kind: .oneYear, date: day(-1), isCompleted: true), of: bike.id)
        try dependencies.store.save(unfinished, of: bike.id)

        // act
        let state = HomeViewState(dependencies)

        // assert
        #expect(state.unfinishedInspection == unfinished)
    }

    @Test func 途中の法定点検の続きを開く() throws {
        // arrange
        let unfinished = Inspection(kind: .twoYear, date: day(0), odometer: 12_000)
        try dependencies.store.save(bike)
        try dependencies.store.save(unfinished, of: bike.id)
        let state = HomeViewState(dependencies)

        // act
        state.resume(unfinished)

        // assert
        guard case .inspection(let form) = state.recordForm else { Issue.record("点検の入力画面が開かない"); return }
        #expect(form.inspection == unfinished)
    }

    // MARK: 一覧

    @Test func 記録を年ごとに新しい順で並べ燃費を付ける() throws {
        // arrange
        let first = Refueling(date: day(-357), odometer: 1_000, liters: 5)
        let second = Refueling(date: day(-2), odometer: 1_200, liters: 5)
        let oil = Maintenance(date: day(-1), title: "オイル交換")
        try dependencies.store.save(bike)
        try dependencies.store.save(first, of: bike.id)
        try dependencies.store.save(second, of: bike.id)
        try dependencies.store.save(oil, of: bike.id)

        // act
        let years = HomeViewState(dependencies).years

        // assert
        #expect(years.map(\.id) == [2026, 2025])
        #expect(years.map { $0.rows.map(\.record) } == [[.maintenance(oil), .refueling(second)], [.refueling(first)]])
        #expect(years.flatMap(\.rows).map(\.kilometersPerLiter) == [nil, 40, nil])
    }

    @Test func 同じ年の記録は月が違っても一つにまとめる() throws {
        // arrange
        try dependencies.store.save(bike)
        try dependencies.store.save(Maintenance(date: day(-1), title: "洗車"), of: bike.id)
        try dependencies.store.save(Maintenance(date: day(-356), title: "オイル交換"), of: bike.id)

        // act
        let years = HomeViewState(dependencies).years

        // assert
        #expect(years.map(\.rows.count) == [2])
    }

    @Test func もう一度試すと画面が読み直す() async {
        // arrange
        let state = HomeViewState(dependencies)

        // act & assert
        await confirmation { confirm in
            withObservationTracking { _ = state.content } onChange: { confirm() }
            state.retry()
        }
    }
}
