import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct InspectionItemViewStateTests {
    private let form: InspectionFormViewState
    private let dependencies: Dependencies
    private let bike = Vehicle(name: "CB150R")
    private let items: [InspectionItem]

    init() throws {
        dependencies = try .test()
        try dependencies.store.save(bike)
        form = InspectionFormViewState(dependencies, of: bike.id)
        items = form.inspection.items
    }

    // MARK: 結果

    @Test func 開いた項目の番号と全体の数を出す() {
        // act
        let state = form.item(items[0].id)

        // assert
        #expect(state.number == 1)
        #expect(state.count == 35)
    }

    @Test func 結果を選ぶと次の未入力の項目へ進む() {
        // arrange
        form.inspection.results[items[1].id] = .good
        let state = form.item(items[0].id)

        // act
        state[.good] = true

        // assert
        #expect(form.inspection.results[items[0].id] == .good)
        #expect(state.item == items[2])
        #expect(state.result == nil)
    }

    @Test func 入力済みの項目を選び直しても進まない() {
        // arrange
        form.inspection.results[items[0].id] = .good
        let state = form.item(items[0].id)

        // act
        state[.notApplicable] = true

        // assert
        #expect(state.item == items[0])
        #expect(state[.notApplicable])
    }

    @Test func 選んだ結果を外すと未入力に戻る() {
        // arrange
        form.inspection.results[items[0].id] = .notApplicable
        let state = form.item(items[0].id)

        // act
        state[.notApplicable] = false

        // assert
        #expect(state.result == nil)
        #expect(state.item == items[0])
    }

    @Test func 整備は複数選べて進まない() {
        // arrange
        let state = form.item(items[0].id)

        // act
        state[.cleaned] = true
        state[.lubricated] = true

        // assert
        #expect(state.item == items[0])
        #expect(state.result == .serviced([.cleaned, .lubricated]))
        #expect(state[.cleaned])
    }

    @Test func 整備をすべて外すと未入力に戻る() {
        // arrange
        form.inspection.results[items[0].id] = .serviced([.cleaned, .lubricated])
        let state = form.item(items[0].id)

        // act
        state[.cleaned] = false
        state[.lubricated] = false

        // assert
        #expect(state.result == nil)
    }

    @Test func 整備から異状なしに変えられる() {
        // arrange
        form.inspection.results[items[0].id] = .serviced([.cleaned])
        let state = form.item(items[0].id)

        // act
        state[.good] = true

        // assert
        #expect(state.result == .good)
    }

    @Test func 異状なしから整備に変えられる() {
        // arrange
        form.inspection.results[items[0].id] = .good
        let state = form.item(items[0].id)

        // act
        state[.adjusted] = true

        // assert
        #expect(state.result == .serviced([.adjusted]))
    }

    // MARK: 項目の移動

    @Test func 未入力の項目があれば終わらない() {
        // arrange
        for item in items.dropFirst() { form.inspection.results[item.id] = .good }

        // act
        let state = form.item(items[0].id)

        // assert
        #expect(!state.isFinished)
    }

    @Test func 最後の項目を入力したら終わる() {
        // arrange
        for item in items.dropFirst() { form.inspection.results[item.id] = .good }
        let state = form.item(items[0].id)

        // act
        state[.good] = true

        // assert
        #expect(state.isFinished)
        #expect(state.item == items[0])
    }

    @Test func 開いた項目より前には戻れない() {
        // act
        let state = form.item(items[0].id)

        // assert
        #expect(!state.canGoBack)
    }

    @Test func 入力せずに次の項目へ進める() {
        // arrange
        let state = form.item(items[0].id)
        state[.good] = true

        // act
        state.goForward()

        // assert
        #expect(state.item == items[2])
    }

    @Test(arguments: [(1, 1), (2, 0)]) func 見てきた順に戻れる(_ count: Int, _ index: Int) {
        // arrange
        let state = form.item(items[0].id)
        state[.good] = true
        state.goForward()

        // act
        for _ in 0..<count { state.goBack() }

        // assert
        #expect(state.item == items[index])
        #expect(state.canGoBack == (index != 0))
    }

    // MARK: 該当なし

    @Test func 同じ箇所の項目をまとめる() {
        // arrange
        let gas = items.filter { $0.id.hasPrefix("gas.") }

        // act
        let state = form.item(gas[0].id)

        // assert
        #expect(gas.count == 2)
        #expect(state.group == gas)
    }

    @Test func 同じ箇所の残りをまとめて該当なしにできる() {
        // arrange
        let gas = items.filter { $0.id.hasPrefix("gas.") }
        let state = form.item(gas[0].id)

        // act
        state.markGroupNotApplicable()

        // assert
        #expect(gas.allSatisfy { form.inspection.results[$0.id] == .notApplicable })
        #expect(state.item.id == "frame.bolt.looseness")
        #expect(state.group == [state.item])
    }

    // MARK: 前回の点検

    @Test func 前回省略した項目は省略できず前回の値を出す() throws {
        // arrange
        let tire = "wheel.tire.condition"
        try dependencies.store.save(Inspection(kind: .oneYear, date: day(-365), odometer: 10_000, results: [tire: .omitted], isCompleted: true), of: bike.id)
        form.inspection.odometer = 11_200

        // act
        let state = form.item(tire)

        // assert
        #expect(!state.canOmit)
        let previous = try #require(state.previous)
        #expect(previous.date == day(-365))
        #expect(previous.odometer == 10_000)
        #expect(previous.wasOmitted)
        #expect(previous.yearlyDistance == 1_200)
    }

    @Test func 前回入力していない項目は省略できて前回の値を出さない() throws {
        // arrange
        try dependencies.store.save(Inspection(kind: .oneYear, date: day(-365), odometer: 10_000, results: ["wheel.tire.condition": .omitted], isCompleted: true), of: bike.id)

        // act
        let state = form.item("electrical.sparkPlug.condition")

        // assert
        #expect(state.canOmit)
        #expect(state.previous == nil)
    }
}
