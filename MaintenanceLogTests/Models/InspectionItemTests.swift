import Testing
@testable import MaintenanceLog

@Suite struct InspectionItemTests {
    @Test func 項目の数は別表第七と同じ() {
        #expect(InspectionItem.all.count == 54)
        #expect(InspectionItem.all.count { !$0.isTwoYearOnly } == 35)
        #expect(InspectionItem.all.count { $0.omissions.contains(.distance) } == 11)
        #expect(InspectionItem.all.filter { $0.omissions.contains(.sparkPlug) }.map(\.id) == ["electrical.sparkPlug.condition"])
    }

    @Test func IDは重ならない() {
        #expect(Set(InspectionItem.all.map(\.id)).count == 54)
    }

    @Test func 見出しと項目名の組は重ならない() {
        #expect(InspectionItem.all.allSatisfy { !$0.heading.isEmpty && !$0.name.isEmpty })
        #expect(Set(InspectionItem.all.map { [$0.device, $0.heading, $0.name] }).count == 54)
    }

    @Test func どの項目にも点検方法がある() {
        #expect(InspectionItem.all.allSatisfy { !$0.methods.isEmpty && $0.methods.allSatisfy { !$0.text.isEmpty } })
    }

    @Test func 装置はひと続きに並んでいる() {
        let devices = InspectionItem.all.grouped(by: \.device)
        #expect(Set(devices.map(\.name)).count == devices.count)
        #expect(devices.flatMap(\.items) == InspectionItem.all)
    }
}
