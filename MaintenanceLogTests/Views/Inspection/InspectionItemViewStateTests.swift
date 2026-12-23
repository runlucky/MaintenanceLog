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

    @Test func 結果を選ぶと次の未入力の項目へ進む() {
        form.inspection.results[items[1].id] = .good
        let state = form.item(items[0].id)
        #expect(state.number == 1)
        #expect(state.count == 35)
        state[.good] = true
        #expect(form.inspection.results[items[0].id] == .good)
        #expect(state.item == items[2])
        #expect(state.result == nil)
    }

    @Test func 入力済みの項目を選び直しても進まない() {
        form.inspection.results[items[0].id] = .good
        let state = form.item(items[0].id)
        state[.notApplicable] = true
        #expect(state.item == items[0])
        #expect(state[.notApplicable])
        state[.notApplicable] = false
        #expect(state.result == nil)
        #expect(state.item == items[0])
    }

    @Test func 整備は複数選べて進まない() {
        let state = form.item(items[0].id)
        state[.cleaned] = true
        state[.lubricated] = true
        #expect(state.item == items[0])
        #expect(state.result == .serviced([.cleaned, .lubricated]))
        #expect(state[.cleaned])
        state[.cleaned] = false
        state[.lubricated] = false
        #expect(state.result == nil)
    }

    @Test func 整備から異状なしに変えられる() {
        let state = form.item(items[0].id)
        state[.cleaned] = true
        state[.good] = true
        #expect(state.result == .good)
        state[.adjusted] = true
        #expect(state.result == .serviced([.adjusted]))
    }

    @Test func 最後の項目を入力したら終わる() {
        for item in items.dropFirst() { form.inspection.results[item.id] = .good }
        let state = form.item(items[0].id)
        #expect(!state.isFinished)
        state[.good] = true
        #expect(state.isFinished)
        #expect(state.item == items[0])
    }

    @Test func 見てきた順に戻れる() {
        let state = form.item(items[0].id)
        #expect(!state.canGoBack)
        state[.good] = true
        state.goForward()
        #expect(state.item == items[2])
        state.goBack()
        #expect(state.item == items[1])
        state.goBack()
        #expect(state.item == items[0])
        #expect(!state.canGoBack)
    }

    @Test func 同じ箇所の残りをまとめて該当なしにできる() throws {
        let gas = items.filter { $0.id.hasPrefix("gas.") }
        #expect(gas.count == 2)
        let state = form.item(gas[0].id)
        #expect(state.group == gas)
        state.markGroupNotApplicable()
        #expect(gas.allSatisfy { form.inspection.results[$0.id] == .notApplicable })
        #expect(state.item.id == "frame.bolt.looseness")
        #expect(state.group == [state.item])
    }

    @Test func 前回省略した項目は省略できず前回の値を出す() throws {
        let tire = "wheel.tire.condition"
        try dependencies.store.save(Inspection(kind: .oneYear, date: day(-365), odometer: 10_000, results: [tire: .omitted], isCompleted: true), of: bike.id)
        form.inspection.odometer = 11_200
        let state = form.item(tire)
        #expect(!state.canOmit)
        let previous = try #require(state.previous)
        #expect(previous.date == day(-365))
        #expect(previous.odometer == 10_000)
        #expect(previous.wasOmitted)
        #expect(previous.yearlyDistance == 1_200)
        #expect(form.item("electrical.sparkPlug.condition").canOmit)
        #expect(form.item("electrical.sparkPlug.condition").previous == nil)
    }
}
