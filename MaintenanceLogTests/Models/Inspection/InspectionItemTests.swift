import Testing
@testable import MaintenanceLog

@Suite struct InspectionItemTests {
    @Test func 項目の数は別表第七と同じ() {
        // act
        let items = InspectionItem.all

        // assert
        #expect(items.count == 54)
        #expect(items.count { !$0.isTwoYearOnly } == 35)
        #expect(items.count { $0.omissions.contains(.distance) } == 11)
        #expect(items.filter { $0.omissions.contains(.sparkPlug) }.map(\.id) == ["electrical.sparkPlug.condition"])
    }

    @Test func IDは重ならない() {
        // act
        let ids = InspectionItem.all.map(\.id)

        // assert
        #expect(Set(ids).count == 54)
    }

    @Test func 見出しと項目名の組は重ならない() {
        // act
        let items = InspectionItem.all

        // assert
        #expect(items.allSatisfy { !$0.heading.isEmpty && !$0.name.isEmpty })
        #expect(Set(items.map { [$0.device, $0.heading, $0.name] }).count == 54)
    }

    @Test func どの項目にも点検方法がある() {
        // act
        let methods = InspectionItem.all.map(\.methods)

        // assert
        #expect(methods.allSatisfy { !$0.isEmpty && $0.allSatisfy { !$0.text.isEmpty } })
    }

    @Test func 装置はひと続きに並んでいる() {
        // act
        let devices = InspectionItem.all.grouped(by: \.device)

        // assert
        #expect(Set(devices.map(\.name)).count == devices.count)
        #expect(devices.flatMap(\.items) == InspectionItem.all)
    }
}
