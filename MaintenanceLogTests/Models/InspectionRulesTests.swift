import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct InspectionRulesTests {
    private let tire = "wheel.tire.condition"
    private let plug = "electrical.sparkPlug.condition"
    private let handlebar = "steering.handlebar.movement"

    private func item(_ id: InspectionItem.ID) throws -> InspectionItem { try #require(InspectionItem.all.first { $0.id == id }) }

    /// 何も足りないものがない点検
    private func complete(_ kind: InspectionKind = .oneYear) -> Inspection {
        var inspection = Inspection(kind: kind, date: day(0), odometer: 12_000, frameNumber: "KC40-1000000", inspector: Performer(name: "見本 太郎"))
        for item in inspection.items { inspection.results[item.id] = .good }
        return inspection
    }

    // MARK: 項目

    @Test func 二年点検は一年点検の項目を含む() {
        #expect(complete(.oneYear).items.count == 35)
        #expect(complete(.twoYear).items.count == 54)
    }

    @Test func 次の未入力の項目を後ろへ探し最後まで来たら先頭に戻る() {
        var inspection = complete()
        let items = inspection.items
        #expect(inspection.nextItem(after: nil) == nil)
        inspection.results[items[3].id] = nil
        inspection.results[items[10].id] = nil
        #expect(inspection.nextItem(after: nil) == items[3])
        #expect(inspection.nextItem(after: items[3].id) == items[10])
        #expect(inspection.nextItem(after: items[10].id) == items[3])
        #expect(inspection.nextItem(after: items[34].id) == items[3])
    }

    // MARK: 省略

    @Test func 走行距離を理由にした省略は続けてできない() throws {
        let rule = { (history: [Inspection]) in OmissionRule(Inspection(kind: .oneYear, date: day(0)), history: history) }
        let omitted = Inspection(kind: .oneYear, date: day(-365), results: [tire: .omitted, plug: .omitted])
        let checked = Inspection(kind: .oneYear, date: day(-730), results: [tire: .good])

        #expect(rule([]).allows(try item(tire)))
        #expect(rule([checked]).allows(try item(tire)))
        #expect(!rule([omitted, checked]).allows(try item(tire)))
        #expect(rule([omitted]).allows(try item(plug)))
        #expect(!rule([]).allows(try item(handlebar)))
    }

    @Test func 前回の点検にはその項目を入力した途中の点検も含める() throws {
        let tire = try item(tire)
        let inspection = Inspection(kind: .oneYear, date: day(0))
        let unfinished = Inspection(kind: .oneYear, date: day(-10), results: [tire.id: .omitted])
        let empty = Inspection(kind: .oneYear, date: day(-5))
        let later = Inspection(kind: .oneYear, date: day(5), results: [tire.id: .good])
        #expect(OmissionRule(inspection, history: [later, empty, unfinished, inspection]).previous(tire) == unfinished)
    }

    @Test func 前回からの距離を一年あたりに直す() throws {
        let tire = try item(tire)
        let inspection = Inspection(kind: .oneYear, date: day(0), odometer: 11_000)
        let previous = Inspection(kind: .oneYear, date: day(-730), odometer: 8_000, results: [tire.id: .good])
        #expect(OmissionRule(inspection, history: [previous]).yearlyDistance(tire, to: inspection) == 1_500)
        #expect(OmissionRule(inspection, history: []).yearlyDistance(tire, to: inspection) == nil)
    }

    // MARK: 足りないもの

    @Test func そろっていれば完了できる() {
        #expect(complete(.oneYear).problems(history: []).isEmpty)
        #expect(complete(.twoYear).problems(history: []).isEmpty)
    }

    @Test func 何も入れていなければすべて足りない() {
        let inspection = Inspection(kind: .oneYear, date: day(0))
        #expect(inspection.problems(history: []) == [.odometer, .number] + inspection.items.map { .result($0) } + [.inspector])
    }

    @Test func 一年点検では二年ごとの項目を見ない() {
        var inspection = complete()
        inspection.results[handlebar] = .serviced([.adjusted])
        #expect(inspection.servicedItems.isEmpty)
        #expect(inspection.problems(history: []).isEmpty)
        inspection.kind = .twoYear
        #expect(inspection.problems(history: []).contains(.summary))
    }

    @Test func 続けて省略した項目は足りないものに出す() throws {
        var inspection = complete()
        inspection.results[tire] = .omitted
        #expect(inspection.problems(history: []).isEmpty)
        let previous = Inspection(kind: .twoYear, date: day(-365), results: [tire: .omitted], isCompleted: true)
        #expect(inspection.problems(history: [previous]) == [.omission(try item(tire))])
    }

    @Test func 整備をしたら概要と実施者も要る() {
        var inspection = complete()
        inspection.results["brake.pad.wear"] = .serviced([.replaced])
        inspection.mechanic = Performer(isOwner: false, name: "見本モータース")
        #expect(inspection.problems(history: []) == [.mechanic, .summary])
        inspection.mechanic?.address = "東京都見本区1-2-3"
        inspection.summary = "パッドを交換"
        #expect(inspection.problems(history: []).isEmpty)
    }

    @Test func 本人以外が点検したら住所も要る() {
        var inspection = complete()
        inspection.inspector = Performer(isOwner: false, name: "見本モータース")
        #expect(inspection.problems(history: []) == [.inspector])
        inspection.inspector.address = "東京都見本区1-2-3"
        #expect(inspection.problems(history: []).isEmpty)
    }

    // MARK: 引き継ぎ

    @Test func 直近の結果が該当なしの項目だけを引き継ぐ() {
        let history = [
            Inspection(kind: .oneYear, date: day(-10), results: [plug: .good, tire: .omitted]),
            Inspection(kind: .twoYear, date: day(-365), results: [plug: .notApplicable, handlebar: .notApplicable, tire: .notApplicable]),
        ]
        #expect(history.notApplicable == [handlebar: .notApplicable])
    }

    @Test func 点検した人は本人とそれ以外を分けて引き継ぐ() {
        let shop = Performer(isOwner: false, name: "見本モータース", address: "東京都見本区1-2-3")
        let history = [
            Inspection(kind: .oneYear, date: day(-10), inspector: shop),
            Inspection(kind: .oneYear, date: day(-365), inspector: Performer(name: "見本 太郎")),
        ]
        #expect(history.lastInspector(isOwner: true) == Performer(name: "見本 太郎"))
        #expect(history.lastInspector(isOwner: false) == shop)
        #expect([Inspection]().lastInspector(isOwner: false) == Performer(isOwner: false))
    }
}
