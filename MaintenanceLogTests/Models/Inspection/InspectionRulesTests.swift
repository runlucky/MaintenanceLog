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

    private func rule(_ history: [Inspection]) -> OmissionRule { OmissionRule(Inspection(kind: .oneYear, date: day(0)), history: history) }

    // MARK: 項目

    @Test(arguments: [(InspectionKind.oneYear, 35), (.twoYear, 54)]) func 二年点検は一年点検より項目が多い(_ kind: InspectionKind, _ count: Int) {
        // arrange
        let inspection = Inspection(kind: kind, date: day(0))

        // act
        let items = inspection.items

        // assert
        #expect(items.count == count)
    }

    @Test(arguments: [(nil, 3), (3, 10), (10, 3), (34, 3)] as [(Int?, Int)])
    func 次の未入力の項目を後ろへ探し最後まで来たら先頭に戻る(_ current: Int?, _ expected: Int) {
        // arrange
        var inspection = complete()
        let items = inspection.items
        inspection.results[items[3].id] = nil
        inspection.results[items[10].id] = nil

        // act
        let next = inspection.nextItem(after: current.map { items[$0].id })

        // assert
        #expect(next == items[expected])
    }

    @Test func すべて入力してあれば次の項目はない() {
        // arrange
        let inspection = complete()

        // act
        let next = inspection.nextItem(after: nil)

        // assert
        #expect(next == nil)
    }

    // MARK: 省略

    @Test func 走行距離を理由にした省略は続けてできない() throws {
        // arrange
        let rule = rule([
            Inspection(kind: .oneYear, date: day(-365), results: [tire: .omitted]),
            Inspection(kind: .oneYear, date: day(-730), results: [tire: .good]),
        ])

        // act
        let allowed = rule.allows(try item(tire))

        // assert
        #expect(!allowed)
    }

    @Test(arguments: [[], [Inspection(kind: .oneYear, date: day(-730), results: ["wheel.tire.condition": .good])]])
    func 前回省略していなければ走行距離を理由に省略できる(_ history: [Inspection]) throws {
        // arrange
        let rule = rule(history)

        // act
        let allowed = rule.allows(try item(tire))

        // assert
        #expect(allowed)
    }

    @Test func 点火プラグは続けて省略できる() throws {
        // arrange
        let rule = rule([Inspection(kind: .oneYear, date: day(-365), results: [plug: .omitted])])

        // act
        let allowed = rule.allows(try item(plug))

        // assert
        #expect(allowed)
    }

    @Test func 省略の決まりがない項目は省略できない() throws {
        // arrange
        let rule = rule([])

        // act
        let allowed = rule.allows(try item(handlebar))

        // assert
        #expect(!allowed)
    }

    @Test func 前回の点検にはその項目を入力した途中の点検も含める() throws {
        // arrange
        let tire = try item(tire)
        let inspection = Inspection(kind: .oneYear, date: day(0))
        let unfinished = Inspection(kind: .oneYear, date: day(-10), results: [tire.id: .omitted])
        let empty = Inspection(kind: .oneYear, date: day(-5))
        let later = Inspection(kind: .oneYear, date: day(5), results: [tire.id: .good])
        let rule = OmissionRule(inspection, history: [later, empty, unfinished, inspection])

        // act
        let previous = rule.previous(tire)

        // assert
        #expect(previous == unfinished)
    }

    @Test func 前回からの距離を一年あたりに直す() throws {
        // arrange
        let tire = try item(tire)
        let inspection = Inspection(kind: .oneYear, date: day(0), odometer: 11_000)
        let previous = Inspection(kind: .oneYear, date: day(-730), odometer: 8_000, results: [tire.id: .good])
        let rule = OmissionRule(inspection, history: [previous])

        // act
        let distance = rule.yearlyDistance(tire, to: inspection)

        // assert
        #expect(distance == 1_500)
    }

    @Test func 前回の点検がなければ一年あたりの距離は出さない() throws {
        // arrange
        let inspection = Inspection(kind: .oneYear, date: day(0), odometer: 11_000)
        let rule = OmissionRule(inspection, history: [])

        // act
        let distance = rule.yearlyDistance(try item(tire), to: inspection)

        // assert
        #expect(distance == nil)
    }

    // MARK: 足りないもの

    @Test(arguments: [InspectionKind.oneYear, .twoYear]) func そろっていれば完了できる(_ kind: InspectionKind) {
        // arrange
        let inspection = complete(kind)

        // act
        let problems = inspection.problems(history: [])

        // assert
        #expect(problems.isEmpty)
    }

    @Test func 何も入れていなければすべて足りない() {
        // arrange
        let inspection = Inspection(kind: .oneYear, date: day(0))

        // act
        let problems = inspection.problems(history: [])

        // assert
        #expect(problems == [.odometer, .number] + inspection.items.map { .result($0) } + [.inspector])
    }

    @Test func 一年点検では二年ごとの項目を見ない() {
        // arrange
        var inspection = complete()
        inspection.results[handlebar] = .serviced([.adjusted])

        // act
        let problems = inspection.problems(history: [])

        // assert
        #expect(problems.isEmpty)
        #expect(inspection.servicedItems.isEmpty)
    }

    @Test func 二年点検に変えると二年ごとの項目も見る() {
        // arrange
        var inspection = complete()
        inspection.results[handlebar] = .serviced([.adjusted])

        // act
        inspection.kind = .twoYear

        // assert
        #expect(inspection.problems(history: []).contains(.summary))
    }

    @Test func 続けて省略した項目は足りないものに出す() throws {
        // arrange
        var inspection = complete()
        inspection.results[tire] = .omitted
        let previous = Inspection(kind: .twoYear, date: day(-365), results: [tire: .omitted], isCompleted: true)

        // act
        let problems = inspection.problems(history: [previous])

        // assert
        #expect(problems == [.omission(try item(tire))])
    }

    @Test func 初めて省略した項目は足りないものに出さない() {
        // arrange
        var inspection = complete()
        inspection.results[tire] = .omitted

        // act
        let problems = inspection.problems(history: [])

        // assert
        #expect(problems.isEmpty)
    }

    @Test func 整備をしたら概要と実施者も要る() {
        // arrange
        var inspection = complete()
        inspection.results["brake.pad.wear"] = .serviced([.replaced])
        inspection.mechanic = Performer(isOwner: false, name: "見本モータース")

        // act
        let problems = inspection.problems(history: [])

        // assert
        #expect(problems == [.mechanic, .summary])
    }

    @Test func 整備をしても概要と実施者がそろっていれば完了できる() {
        // arrange
        var inspection = complete()
        inspection.results["brake.pad.wear"] = .serviced([.replaced])
        inspection.mechanic = Performer(isOwner: false, name: "見本モータース", address: "東京都見本区1-2-3")
        inspection.summary = "パッドを交換"

        // act
        let problems = inspection.problems(history: [])

        // assert
        #expect(problems.isEmpty)
    }

    @Test(arguments: [("", [InspectionProblem.inspector]), ("東京都見本区1-2-3", [])])
    func 本人以外が点検したら住所も要る(_ address: String, _ expected: [InspectionProblem]) {
        // arrange
        var inspection = complete()
        inspection.inspector = Performer(isOwner: false, name: "見本モータース", address: address)

        // act
        let problems = inspection.problems(history: [])

        // assert
        #expect(problems == expected)
    }

    // MARK: 引き継ぎ

    @Test func 直近の結果が該当なしの項目だけを引き継ぐ() {
        // arrange
        let history = [
            Inspection(kind: .oneYear, date: day(-10), results: [plug: .good, tire: .omitted]),
            Inspection(kind: .twoYear, date: day(-365), results: [plug: .notApplicable, handlebar: .notApplicable, tire: .notApplicable]),
        ]

        // act
        let results = history.notApplicable

        // assert
        #expect(results == [handlebar: .notApplicable])
    }

    @Test func 点検した人は本人とそれ以外を分けて引き継ぐ() {
        // arrange
        let owner = Performer(name: "見本 太郎")
        let shop = Performer(isOwner: false, name: "見本モータース", address: "東京都見本区1-2-3")
        let history = [
            Inspection(kind: .oneYear, date: day(-10), inspector: shop),
            Inspection(kind: .oneYear, date: day(-365), inspector: owner),
        ]

        // act
        let inspectors = [true, false].map { history.lastInspector(isOwner: $0) }

        // assert
        #expect(inspectors == [owner, shop])
    }

    @Test func 点検の記録がなければ点検した人は空欄にする() {
        // arrange
        let history: [Inspection] = []

        // act
        let inspector = history.lastInspector(isOwner: false)

        // assert
        #expect(inspector == Performer(isOwner: false))
    }
}
