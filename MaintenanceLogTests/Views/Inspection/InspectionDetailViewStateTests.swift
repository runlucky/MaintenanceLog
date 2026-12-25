import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct InspectionDetailViewStateTests {
    private let dependencies: Dependencies
    private let bike = Vehicle(name: "CB150R")

    init() throws {
        dependencies = try .test()
        try dependencies.store.save(bike)
    }

    @Test func 消したあとも閉じるまで内容を出しておく() throws {
        let inspection = Inspection(kind: .oneYear, date: day(-10), odometer: 11_000, isCompleted: true)
        try dependencies.store.save(inspection, of: bike.id)
        let state = InspectionDetailViewState(dependencies, id: inspection.id, of: bike.id)
        #expect(state.inspection == inspection)
        try state.delete()
        #expect(state.inspection == inspection)
        #expect(dependencies.store.inspections(of: bike.id).isEmpty)
    }

    @Test func ほかの記録との走行距離の食い違いを出す() throws {
        let inspection = Inspection(kind: .oneYear, date: day(-10), odometer: 11_000, isCompleted: true)
        try dependencies.store.save(inspection, of: bike.id)
        let state = InspectionDetailViewState(dependencies, id: inspection.id, of: bike.id)
        #expect(state.conflict == nil)
        try dependencies.store.save(Refueling(date: day(-20), odometer: 12_000, liters: 5), of: bike.id)
        #expect(state.conflict?.odometer == 12_000)
    }

    @Test func 編集では開いている点検をそのまま渡す() throws {
        let inspection = Inspection(kind: .oneYear, date: day(-10), odometer: 11_000, isCompleted: true)
        try dependencies.store.save(inspection, of: bike.id)
        let state = InspectionDetailViewState(dependencies, id: inspection.id, of: bike.id)
        state.edit()
        #expect(state.form?.inspection == inspection)
        #expect(state.form?.isCompleted == true)
    }
}
