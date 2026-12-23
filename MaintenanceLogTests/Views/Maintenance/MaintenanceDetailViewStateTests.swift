import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct MaintenanceDetailViewStateTests {
    private let dependencies: Dependencies
    private let bike = Vehicle(name: "CB150R")

    init() throws {
        dependencies = try .test()
        try dependencies.store.save(bike)
    }

    private func save(_ maintenance: Maintenance) throws { try dependencies.store.save(maintenance, of: bike.id) }

    @Test func 消したあとも画面が閉じるまでは内容を出す() throws {
        let oil = Maintenance(date: day(-10), title: "オイル交換")
        try save(oil)
        let state = MaintenanceDetailViewState(dependencies, id: oil.id, of: bike.id)
        #expect(state.maintenance == oil)
        try state.delete()
        #expect(state.maintenance == oil)
        #expect(dependencies.store.maintenance(oil.id) == nil)
    }

    @Test func ほかの端末で消された記録はnilになる() throws {
        let oil = Maintenance(date: day(-10), title: "オイル交換")
        try save(oil)
        let state = MaintenanceDetailViewState(dependencies, id: oil.id, of: bike.id)
        try dependencies.store.delete(Record.ID(kind: .maintenance, value: oil.id))
        #expect(state.maintenance == nil)
    }
}
