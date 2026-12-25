import SwiftUI

struct InspectionFormView: View {
    @Bindable var state: InspectionFormViewState
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack(path: $state.path) {
            InspectionFormContentView(state: state)
                .navigationTitle("法定点検")
                .navigationSubtitle(state.vehicleName)
                .navigationBarTitleDisplayMode(.inline)
                .navigationDestination(for: InspectionFormViewState.Route.self) { route in
                    switch route {
                    case .items: InspectionItemsView(state: state)
                    case .item(let id): InspectionItemView(state: state.item(id))
                    }
                }
        }
        .onChange(of: scenePhase) { state.saveProgress() }
        .onDisappear { state.saveProgress() }
        .savingFailureAlert($state.failed)
    }
}

private struct InspectionFormContentView: View {
    @Bindable var state: InspectionFormViewState

    var body: some View {
        let inspection = state.inspection
        ScrollViewReader { scroll in
            Form {
                if state.isDeleted {
                    DeletedRecordView()
                } else {
                    if state.isCompletedElsewhere {
                        Label("ほかの端末で完了にした点検です。ここで直した内容を残すには、「完了にする」を押してください。", systemImage: "exclamationmark.triangle")
                    }
                    BasicsSectionView(kind: $state.inspection.kind, date: $state.inspection.date, odometer: $state.inspection.odometer, today: state.today)
                    NumbersSectionView(frameNumber: $state.inspection.frameNumber, plateNumber: $state.inspection.plateNumber)
                    ItemsSectionView(filled: inspection.filledCount, count: inspection.items.count, next: state.nextItem)
                    Section("点検した人") {
                        Picker("点検した人", selection: $state.inspectorIsOwner) {
                            Text("自分").tag(true)
                            Text("店など、自分以外").tag(false)
                        }
                        .pickerStyle(.segmented)
                        .id(InspectionProblem.inspector)
                        PerformerFieldsView(performer: $state.inspection.inspector)
                    }
                    ServiceSectionView(inspection: $state.inspection, servicedOn: $state.servicedOn, mechanicIsOwner: $state.mechanicIsOwner, today: state.today)
                    Section {
                        NumberFieldView("金額", value: $state.inspection.amount, unit: "円")
                            .keyboardType(.numberPad)
                    }
                    AttachmentsFormSectionView(
                        title: "添付", allowsPDF: true, attachments: $state.inspection.attachments, loader: state.attachmentLoader, data: state.data
                    )
                    ProblemsSectionView(problems: state.problems, next: state.nextItem) { problem in
                        withAnimation { scroll.scrollTo(problem, anchor: .center) }
                    }
                }
            }
            .scrollDismissesKeyboard(.immediately)
        }
        .modifier(FinishButtons(state: state))
    }
}

private struct BasicsSectionView: View {
    @Binding var kind: InspectionKind
    @Binding var date: Date
    @Binding var odometer: Int?
    let today: Date

    var body: some View {
        Section {
            Picker("種類", selection: $kind) {
                ForEach(InspectionKind.allCases, id: \.self) { Text($0.title) }
            }
            .pickerStyle(.segmented)
            DatePicker("点検日", selection: $date, in: ...max(date, today), displayedComponents: .date)
            NumberFieldView("総走行距離", value: $odometer, unit: "km", isRequired: true)
                .keyboardType(.numberPad)
                .id(InspectionProblem.odometer)
        } footer: {
            Text("251cc以上の新車は、2年目も1年点検で、3年目が2年点検です。")
        }
    }
}

private struct NumbersSectionView: View {
    @Binding var frameNumber: String
    @Binding var plateNumber: String

    var body: some View {
        Section {
            LabeledTextFieldView("車台番号", text: $frameNumber)
                .textInputAutocapitalization(.characters)
                .id(InspectionProblem.number)
            LabeledTextFieldView("ナンバー", text: $plateNumber)
        } header: {
            Text("車台番号とナンバー")
        } footer: {
            Text("法律で必要なのは、250cc以下が車台番号、251cc以上がナンバーです。")
        }
        .autocorrectionDisabled()
    }
}

private struct ItemsSectionView: View {
    let filled: Int
    let count: Int
    let next: InspectionItem?

    var body: some View {
        Section("点検項目") {
            if let next {
                NavigationLink(value: InspectionFormViewState.Route.item(next.id)) {
                    Label(filled == 0 ? "最初の項目から入力" : "続きから入力", systemImage: "play.circle.fill")
                        .font(.headline)
                }
            }
            NavigationLink(value: InspectionFormViewState.Route.items) {
                LabeledContent("項目の一覧") { Text("\(filled) / \(count)") }
            }
        }
    }
}

private struct PerformerFieldsView: View {
    @Binding var performer: Performer

    var body: some View {
        LabeledTextFieldView(performer.isOwner ? "氏名" : "氏名か店名", text: $performer.name, isRequired: true)
            .textContentType(performer.isOwner ? .name : .organizationName)
        if !performer.isOwner {
            LabeledTextFieldView("住所", text: $performer.address, isRequired: true, axis: .vertical)
                .textContentType(.fullStreetAddress)
        }
    }
}

private struct ServiceSectionView: View {
    @Binding var inspection: Inspection
    @Binding var servicedOn: Date
    @Binding var mechanicIsOwner: Bool?
    let today: Date

    var body: some View {
        let items = inspection.servicedItems
        Section {
            TextField("整備の概要", text: $inspection.summary, prompt: Text(items.isEmpty ? "任意" : "必須"), axis: .vertical)
                .lineLimit(3...)
                .accessibilityLabel("整備の概要")
                .id(InspectionProblem.summary)
            if !items.isEmpty {
                ForEach(items) { InspectionItemRowView(item: $0, result: inspection.results[$0.id]) }
                DatePicker("整備を完了した日", selection: $servicedOn, in: inspection.date...max(inspection.date, today), displayedComponents: .date)
                Picker("整備した人", selection: $mechanicIsOwner) {
                    Text("点検した人と同じ").tag(Bool?.none)
                    Text("自分").tag(Bool?.some(true))
                    Text("店など、自分以外").tag(Bool?.some(false))
                }
                .id(InspectionProblem.mechanic)
                if let mechanic = Binding($inspection.mechanic) { PerformerFieldsView(performer: mechanic) }
            }
        } header: {
            Text("整備の概要")
        } footer: {
            Text("交換した部品、ブレーキパッドの厚み、分解した箇所(店の記録簿では○で囲んだ項目)などを書きます。")
        }
    }
}

/// 完了にするのに足りないもの。タップすると、その欄へ移動する
private struct ProblemsSectionView: View {
    let problems: [InspectionProblem]
    let next: InspectionItem?
    let scroll: (InspectionProblem) -> Void

    var body: some View {
        let unfilled = problems.count { if case .result = $0 { true } else { false } }
        Section("完了に必要なもの") {
            if problems.isEmpty {
                Label("すべてそろいました", systemImage: "checkmark.circle.fill")
            }
            if let next, 0 < unfilled {
                NavigationLink(value: InspectionFormViewState.Route.item(next.id)) { Text("点検項目の結果(あと\(unfilled)個)") }
            }
            ForEach(problems, id: \.self) { problem in
                switch problem {
                case .result: EmptyView()
                case .omission(let item):
                    NavigationLink(value: InspectionFormViewState.Route.item(item.id)) {
                        VStack(alignment: .leading) {
                            JapaneseTextView("\(item.heading) \(item.name)")
                            Text("続けて省略することはできません").font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                case .odometer: Button("総走行距離") { scroll(problem) }
                case .number: Button("車台番号かナンバー") { scroll(problem) }
                case .inspector: Button("点検した人の名前など") { scroll(problem) }
                case .mechanic: Button("整備した人の名前など") { scroll(problem) }
                case .summary: Button("整備の概要") { scroll(problem) }
                }
            }
        }
    }
}

/// 途中の点検なら「閉じる」と「完了にする」、完了した点検なら「キャンセル」と「保存」
private struct FinishButtons: ViewModifier {
    let state: InspectionFormViewState
    @State private var confirming = false
    @Environment(\.dismiss) private var dismiss

    func body(content: Content) -> some View {
        if state.isCompleted {
            content.modifier(SaveOrCancel(state: state))
        } else {
            content
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("閉じる", role: .close) {
                            state.saveProgress()
                            if !state.failed { dismiss() }
                        }
                        .disabled(state.attachmentLoader.loading)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("完了にする", role: .confirm) { confirming = true }
                            .disabled(!state.canSave)
                    }
                }
                .alert("この内容で完了にしますか?", isPresented: $confirming) {
                    Button("完了にする", action: complete)
                    Button("直す", role: .cancel) {}
                } message: {
                    CompletionMessageView(state: state)
                }
                .interactiveDismissDisabled(state.attachmentLoader.loading)
        }
    }

    private func complete() {
        do {
            try state.save()
            dismiss()
        } catch {
            state.failed = true
        }
    }
}

private struct CompletionMessageView: View {
    let state: InspectionFormViewState

    var body: some View {
        let inspection = state.inspection
        let summary = Text("""
            点検日 \(inspection.date, format: .dateTime.year().month().day())
            総走行距離 \(inspection.odometer ?? 0) km
            点検した人 \(inspection.inspector.name)
            """)
        if let conflict = state.conflict { Text("\(summary)\n\n走行距離が\(Text(conflict.message))") } else { summary }
    }
}

#if DEBUG
#Preview {
    let dependencies = Dependencies.sample()
    InspectionFormView(state: InspectionFormViewState(dependencies, of: dependencies.vehicle.id))
}
#endif
