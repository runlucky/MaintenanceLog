import SwiftUI

/// 点検項目の一覧
struct InspectionItemsView: View {
    let state: InspectionFormViewState

    var body: some View {
        let inspection = state.inspection
        List(inspection.items.grouped(by: \.device)) { device in
            Section {
                ForEach(device.items) { item in
                    NavigationLink(value: InspectionFormViewState.Route.item(item.id)) {
                        InspectionItemRow(item: item, result: inspection.results[item.id])
                    }
                }
            } header: {
                JapaneseText(device.name)
            }
        }
        .navigationTitle("点検項目")
        .navigationBarTitleDisplayMode(.inline)
        .navigationSubtitle(Text("\(inspection.filledCount) / \(inspection.items.count)"))
    }
}

/// 箇所、項目名、結果の1行
struct InspectionItemRow: View {
    let item: InspectionItem
    let result: InspectionResult?

    var body: some View {
        LabeledContent {
            switch result {
            case .good, .serviced:
                Text(verbatim: result?.symbol ?? "")
                    .foregroundStyle(.primary)
                    .accessibilityLabel(result?.title ?? "")
            case .notApplicable, .omitted:
                Text(result?.title ?? "")
            case nil:
                Text("未入力")
                    .foregroundStyle(.tertiary)
            }
        } label: {
            VStack(alignment: .leading) {
                JapaneseText(item.heading)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                JapaneseText(item.name)
            }
        }
    }
}
