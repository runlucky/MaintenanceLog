import SwiftUI

/// 点検整備記録簿のPDF。見せる相手は日本の機関なので、端末の設定によらず日本語と西暦で作る
struct InspectionReport {
    let inspection: Inspection
    private let paper = CGSize(width: 595.2, height: 841.8)

    init(inspection: Inspection) { self.inspection = inspection }

    var fileName: String {
        "点検整備記録簿 \(inspection.date.formatted(Date.ISO8601FormatStyle(timeZone: .japan).year().month().day())).pdf"
    }

    var pdf: Data? {
        let data = NSMutableData()
        var box = CGRect(origin: .zero, size: paper)
        guard let consumer = CGDataConsumer(data: data), let context = CGContext(consumer: consumer, mediaBox: &box, nil) else { return nil }
        for page in pages {
            ImageRenderer(content: page.frame(width: paper.width, height: paper.height, alignment: .top)).render { _, draw in
                context.beginPDFPage(nil)
                draw(context)
                context.endPDFPage()
            }
        }
        context.closePDF()
        return data as Data
    }

    /// 1枚に入りきらない整備の概要は、続きを次のページに送る
    private var pages: [ReportPageView] {
        var texts: [String] = []
        var rest = Substring(inspection.summary)
        repeat {
            let head = head(of: rest, onFirstPage: texts.isEmpty)
            texts.append(String(head))
            rest = rest[head.endIndex...].drop(while: \.isNewline)
        } while !rest.isEmpty
        return texts.enumerated().map { ReportPageView(inspection: inspection, columns: columns, summary: $1, number: $0 + 1, count: texts.count) }
    }

    /// 左右の2列に分けた項目の表
    private var columns: [[ReportDevice]] {
        let items = inspection.items
        // 装置の見出しの分を足して、だいたい同じ長さになる所で分ける
        let half = items.count / 2 + 2
        return [items[..<half], items[half...]].map { column in
            Array(column).grouped(by: \.device).map { ReportDevice(name: $0.name, parts: $0.items.grouped(by: \.part)) }
        }
    }

    /// 1ページに入る、いちばん長い先頭の部分
    private func head(of text: Substring, onFirstPage: Bool) -> Substring {
        if fits(text, onFirstPage: onFirstPage) { return text }
        var lengths = (onFirstPage ? 0 : 1)..<text.count
        while 1 < lengths.count {
            let middle = lengths.lowerBound + lengths.count / 2
            lengths = fits(text.prefix(middle), onFirstPage: onFirstPage) ? middle..<lengths.upperBound : lengths.lowerBound..<middle
        }
        return text.prefix(lengths.lowerBound)
    }

    private func fits(_ text: Substring, onFirstPage: Bool) -> Bool {
        let renderer = ImageRenderer(content: ReportPageView(inspection: inspection, columns: columns, summary: String(text), number: onFirstPage ? 1 : 2, count: 2))
        renderer.proposedSize = ProposedViewSize(width: paper.width, height: nil)
        var height = CGFloat.infinity
        renderer.render { size, _ in height = size.height }
        return height <= paper.height
    }
}

/// 装置の項目を、箇所ごとにまとめたもの
private struct ReportDevice: Identifiable {
    let name: String
    let parts: [InspectionGroup]
    var id: InspectionItem.ID? { parts.first?.id }
}

private struct ReportPageView: View {
    let inspection: Inspection
    let columns: [[ReportDevice]]
    let summary: String
    let number: Int
    let count: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: "点検整備記録簿")
                    .font(.system(size: 16, weight: .bold))
                Text(verbatim: "二輪自動車 \(inspection.kind == .oneYear ? "1年点検" : "2年点検")(自動車点検基準 別表第7)")
                Spacer()
                Text(verbatim: "\(number)/\(count)")
            }
            if number == 1 {
                ReportFieldsView(inspection: inspection)
                HStack(alignment: .top, spacing: 8) {
                    ForEach(columns, id: \.first?.id) { ResultColumnView(devices: $0, results: inspection.results) }
                }
                Text(verbatim: """
                    レ 異状なし  × 交換  △ 修理  A 調整  T 締付  C 清掃  L 給油  該当なし 装置が付いていない  省略 次の※により省略
                    ※1 前回の点検からの走行距離が1年あたり1,500km以下のとき省略できる(前回の点検をしていないときを除く)  ※2 白金プラグかイリジウム・プラグのとき省略できる
                    """)
                    .font(.system(size: 6.5))
            } else {
                Text(verbatim: "点検の年月日 \(inspection.date.japanese)  車台番号 \(inspection.frameNumber)  車両番号 \(inspection.plateNumber)")
            }
            Text(verbatim: number == 1 ? "整備の概要" : "整備の概要(続き)")
                .bold()
            Text(verbatim: summary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.system(size: 8))
        .foregroundStyle(.black)
        .padding(EdgeInsets(top: 30, leading: 40, bottom: 30, trailing: 40))
        .background(.white)
        .typesettingLanguage(.init(languageCode: .japanese))
        .environment(\.colorScheme, .light)
    }
}

/// 点検日や実施者などの欄
private struct ReportFieldsView: View {
    let inspection: Inspection

    var body: some View {
        let serviced = !inspection.servicedItems.isEmpty
        Grid(horizontalSpacing: 0, verticalSpacing: 0) {
            GridRow {
                ReportFieldView(title: "点検の年月日", value: inspection.date.japanese)
                ReportFieldView(title: "点検時の総走行距離", value: "\((inspection.odometer ?? 0).formatted(.number.locale(.japan))) km")
            }
            GridRow {
                ReportFieldView(title: "車台番号", value: inspection.frameNumber)
                ReportFieldView(title: "車両番号", value: inspection.plateNumber)
            }
            GridRow {
                ReportFieldView(title: "点検を実施した者", value: inspection.inspector.reported)
                ReportFieldView(title: "整備を実施した者", value: serviced ? inspection.mechanic?.reported ?? "点検と同じ" : "整備なし")
            }
            GridRow {
                ReportFieldView(title: "整備を完了した年月日", value: inspection.serviceDate?.japanese ?? "整備なし")
                    .gridCellColumns(2)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .border(.black, width: 0.5)
    }
}

private struct ReportFieldView: View {
    let title: String
    let value: String

    var body: some View {
        HStack(spacing: 0) {
            Text(verbatim: title)
                .font(.system(size: 7))
                .frame(width: 88, alignment: .leading)
                .padding(3)
                .frame(maxHeight: .infinity)
                .background(Color(white: 0.92))
            Text(verbatim: value)
                .font(.system(size: 9))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(3)
        }
        .frame(maxHeight: .infinity)
        .border(.black, width: 0.3)
    }
}

private struct ResultColumnView: View {
    let devices: [ReportDevice]
    let results: [InspectionItem.ID: InspectionResult]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(devices) { device in
                Text(verbatim: device.name)
                    .bold()
                    .padding(.horizontal, 3)
                    .padding(.vertical, 1.2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(white: 0.88))
                    .border(.black, width: 0.3)
                ForEach(device.parts) { part in
                    HStack(spacing: 0) {
                        if !part.name.isEmpty {
                            Text(verbatim: part.name)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.horizontal, 3)
                                .frame(width: 88, alignment: .leading)
                        }
                        VStack(spacing: 0) {
                            ForEach(part.items) { ResultRowView(item: $0, result: results[$0.id]) }
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .border(.black, width: 0.3)
                }
            }
        }
    }
}

private struct ResultRowView: View {
    let item: InspectionItem
    let result: InspectionResult?

    var body: some View {
        HStack(spacing: 0) {
            Text(verbatim: item.name + (item.omissions.contains(.distance) ? " ※1" : "") + (item.omissions.contains(.sparkPlug) ? " ※2" : ""))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 3)
                .padding(.vertical, 1.2)
            Text(verbatim: result?.symbol ?? "")
                .fontWeight(.semibold)
                .fixedSize()
                .frame(width: 46)
                .frame(maxHeight: .infinity)
                .border(.black, width: 0.3)
        }
        .frame(maxHeight: .infinity)
        .border(.black, width: 0.3)
    }
}

private extension Performer {
    var reported: String { isOwner ? "\(name)(使用者)" : "\(name)\n\(address)" }
}

private extension Locale {
    static let japan = Locale(identifier: "ja_JP")
}

private extension TimeZone {
    static let japan = TimeZone(identifier: "Asia/Tokyo")!
}

private extension Date {
    var japanese: String {
        formatted(Date.FormatStyle(locale: .japan, calendar: .gregorian, timeZone: .japan).year().month().day())
    }
}
