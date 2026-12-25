import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct InspectionDetailViewStateTests {
    private let dependencies: Dependencies
    private let bike = Vehicle(name: "CB150R")
    private let inspection = Inspection(kind: .oneYear, date: day(-10), odometer: 11_000, isCompleted: true)

    init() throws {
        dependencies = try .test()
        try dependencies.store.save(bike)
        try dependencies.store.save(inspection, of: bike.id)
    }

    @Test func 点検の内容を出す() {
        // act
        let state = InspectionDetailViewState(dependencies, id: inspection.id, of: bike.id)

        // assert
        #expect(state.inspection == inspection)
        #expect(state.conflict == nil)
    }

    @Test func 消したあとも閉じるまで内容を出しておく() throws {
        // arrange
        let state = InspectionDetailViewState(dependencies, id: inspection.id, of: bike.id)

        // act
        try state.delete()

        // assert
        #expect(state.inspection == inspection)
        #expect(dependencies.store.inspections(of: bike.id).isEmpty)
    }

    @Test func ほかの記録との走行距離の食い違いを出す() throws {
        // arrange
        let state = InspectionDetailViewState(dependencies, id: inspection.id, of: bike.id)

        // act
        try dependencies.store.save(Refueling(date: day(-20), odometer: 12_000, liters: 5), of: bike.id)

        // assert
        #expect(state.conflict?.odometer == 12_000)
    }

    @Test func 編集では開いている点検をそのまま渡す() {
        // arrange
        let state = InspectionDetailViewState(dependencies, id: inspection.id, of: bike.id)

        // act
        state.edit()

        // assert
        #expect(state.form?.inspection == inspection)
        #expect(state.form?.isCompleted == true)
    }
}
