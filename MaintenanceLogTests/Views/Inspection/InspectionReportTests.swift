import Foundation
import PDFKit
import Testing
@testable import MaintenanceLog

@Suite struct InspectionReportTests {
    private let inspection: Inspection = {
        var inspection = Inspection(
            kind: .twoYear, date: day(0), odometer: 12_345, frameNumber: "KC40-1000000", plateNumber: "多摩 さ 12-34",
            inspector: Performer(name: "見本太郎"), mechanic: Performer(isOwner: false, name: "見本モータース", address: "東京都見本区1-2-3"),
            summary: "パッドを交換", servicedOn: day(1), isCompleted: true
        )
        for item in inspection.items { inspection.results[item.id] = .good }
        inspection.results["brake.pad.wear"] = .serviced([.replaced, .cleaned])
        inspection.results["gas.pipe.leak"] = .notApplicable
        inspection.results["wheel.tire.condition"] = .omitted
        return inspection
    }()

    private func document(_ inspection: Inspection) throws -> PDFDocument {
        try #require(InspectionReport(inspection: inspection).pdf.flatMap { PDFDocument(data: $0) })
    }

    /// すべてのページの文章。詰めて組んだ読点は半角として取り出されるので、書き方の違いをなくす
    private func text(_ document: PDFDocument) -> String {
        (0..<document.pageCount).compactMap { document.page(at: $0)?.string }.joined().filter { !$0.isWhitespace }.comparable
    }

    @Test func 法定の記載事項と全項目がA4一枚に入る() throws {
        // act
        let document = try document(inspection)

        // assert
        #expect(document.pageCount == 1)
        let size = try #require(document.page(at: 0)).bounds(for: .mediaBox).size
        #expect(abs(size.width - 595.2) < 1 && abs(size.height - 841.8) < 1)

        let text = text(document)
        for value in [
            "点検整備記録簿", "2年点検", "2026年12月23日", "2026年12月24日", "12,345km", "KC40-1000000", "多摩さ12-34",
            "見本太郎(使用者)", "見本モータース", "東京都見本区1-2-3", "パッドを交換", "×C", "該当なし", "省略",
        ] {
            #expect(text.contains(value.comparable), "\(value)がない")
        }
        for item in inspection.items { #expect(text.contains(item.name.comparable), "\(item.name)がない") }
    }

    @Test func ファイル名はPDFの中と同じ日付になる() throws {
        // arrange
        var inspection = inspection
        inspection.date = try Date("2026-12-23T08:00:00+09:00", strategy: .iso8601)

        // act
        let report = InspectionReport(inspection: inspection)

        // assert
        #expect(report.fileName == "点検整備記録簿 2026-12-23.pdf")
    }

    @Test func 整備をしていなければ空欄にせず整備なしと書く() throws {
        // arrange
        var inspection = inspection
        inspection.kind = .oneYear
        inspection.results["brake.pad.wear"] = .good
        inspection.mechanic = nil
        inspection.summary = ""

        // act
        let document = try document(inspection)

        // assert
        let text = text(document)
        #expect(text.contains("1年点検"))
        #expect(text.components(separatedBy: "整備なし".comparable).count == 3)
    }

    @Test func 長い概要は切らずに次のページへ続ける() throws {
        // arrange
        var inspection = inspection
        inspection.summary = (1...120).map { "作業\($0)番 ブレーキ・パッドを交換し、キャリパを清掃した。" }.joined(separator: "\n")

        // act
        let document = try document(inspection)

        // assert
        #expect(2 <= document.pageCount)
        let text = text(document)
        for number in 1...120 { #expect(text.contains("作業\(number)番".comparable), "\(number)番がない") }
    }
}
