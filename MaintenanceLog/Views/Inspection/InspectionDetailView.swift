import SwiftUI

struct InspectionDetailView: View {
    @State private var state: InspectionDetailViewState

    init(state: InspectionDetailViewState) { self.state = state }

    var body: some View {
        if let inspection = state.inspection {
            List {
                if inspection.isCompleted {
                    ReportSectionView(inspection: inspection, open: state.report.open)
                } else {
                    ProgressSectionView(inspection: inspection, resume: state.edit)
                }
                InspectionSummarySectionView(inspection: inspection, conflict: state.conflict)
                ServiceSectionView(inspection: inspection)
                if inspection.amount != nil || !inspection.attachments.isEmpty {
                    Section("金額と添付") {
                        if let amount = inspection.amount {
                            LabeledContent("金額") { Text(amount, format: .currency(code: "JPY")) }
                        }
                        if !inspection.attachments.isEmpty { AttachmentStripView(inspection.attachments, data: state.data) }
                    }
                }
                ForEach(state.devices) { device in
                    Section {
                        ForEach(device.items) { InspectionItemRowView(item: $0, result: inspection.results[$0.id]) }
                    } header: {
                        JapaneseTextView(device.name)
                    }
                }
                DeleteSectionView(message: inspection.isCompleted ? "法定点検の記録簿は、記載した日から2年間の保存が必要です。" : nil, delete: state.delete)
            }
            .navigationTitle(Text(inspection.kind.title))
            .toolbar { if inspection.isCompleted { Button("編集", action: state.edit) } }
            .sheet(item: $state.form) { InspectionFormView(state: $0) }
            .filePreview(state.report)
        } else {
            DeletedRecordView()
        }
    }
}

private struct ReportSectionView: View {
    let inspection: Inspection
    let open: (Data?, String) -> Void

    var body: some View {
        Section {
            Button("記録簿を表示", systemImage: "text.document") {
                let report = InspectionReport(inspection: inspection)
                open(report.pdf, report.fileName)
            }
            .font(.headline)
        } footer: {
            Text("印刷と共有も、開いた画面からできます。")
        }
    }
}

private struct ProgressSectionView: View {
    let inspection: Inspection
    let resume: () -> Void

    var body: some View {
        Section {
            LabeledContent("入力した項目") { Text("\(inspection.filledCount) / \(inspection.items.count)") }
            Button("続きを入力", systemImage: "play.circle.fill", action: resume)
                .font(.headline)
        }
    }
}

private struct InspectionSummarySectionView: View {
    let inspection: Inspection
    let conflict: OdometerConflict?

    var body: some View {
        Section("点検") {
            LabeledContent("点検日") { Text(inspection.date, format: .dateTime.year().month().day()) }
            if let odometer = inspection.odometer { OdometerRowView(odometer: odometer, conflict: conflict) }
            LabeledContent("車台番号") { Text(inspection.frameNumber) }
            LabeledContent("ナンバー") { Text(inspection.plateNumber) }
            PerformerRowView(title: "点検した人", performer: inspection.inspector)
        }
    }
}

private struct ServiceSectionView: View {
    let inspection: Inspection

    var body: some View {
        Section("整備") {
            if !inspection.summary.isEmpty { Text(inspection.summary).textSelection(.enabled) }
            if inspection.servicedItems.isEmpty {
                Text("整備なし").foregroundStyle(.secondary)
            } else {
                if let date = inspection.serviceDate {
                    LabeledContent("整備を完了した日") { Text(date, format: .dateTime.year().month().day()) }
                }
                PerformerRowView(title: "整備した人", performer: inspection.mechanic ?? inspection.inspector)
            }
        }
    }
}

private struct PerformerRowView: View {
    let title: LocalizedStringKey
    let performer: Performer

    var body: some View {
        LabeledContent(title) {
            VStack(alignment: .trailing) {
                Text(performer.name)
                if !performer.isOwner { Text(performer.address).font(.subheadline) }
            }
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = Dependencies.sample()
    let id = dependencies.store.inspections(of: dependencies.vehicle.id)[0].id
    NavigationStack { InspectionDetailView(state: InspectionDetailViewState(dependencies, id: id, of: dependencies.vehicle.id)) }
}
#endif
