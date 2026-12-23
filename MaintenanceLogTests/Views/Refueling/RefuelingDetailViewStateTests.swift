import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct RefuelingDetailViewStateTests {
    @Test func 燃費と走行距離の食い違いを出す() throws {
        let dependencies = try Dependencies.test()
        let store = dependencies.store
        let bike = Vehicle(name: "CB150R")
        let refueling = Refueling(date: day(-5), odometer: 1_200, liters: 5)
        try store.save(bike)
        try store.save(Refueling(date: day(-9), odometer: 1_000, liters: 5), of: bike.id)
        try store.save(refueling, of: bike.id)
        let state = RefuelingDetailViewState(dependencies, id: refueling.id, of: bike.id)
        #expect(state.kilometersPerLiter == 40)
        #expect(state.conflict == nil)

        try store.save(Maintenance(date: day(-1), title: "洗車", odometer: 1_100), of: bike.id)
        #expect(state.conflict?.odometer == 1_100)
    }
}
