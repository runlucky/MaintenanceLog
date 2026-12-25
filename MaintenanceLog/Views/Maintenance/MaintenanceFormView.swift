import SwiftUI

struct MaintenanceFormView: View {
    @Bindable var state: MaintenanceFormViewState
    @FocusState private var editingTitle: Bool

    var body: some View {
        FormSheetView(state.isNew ? "整備を記録" : "整備を編集", vehicleName: state.vehicleName, state) {
            Section {
                TextField("タイトル", text: $state.draft.title, prompt: Text("オイル交換、自動車税など"))
                    .focused($editingTitle)
                    .accessibilityLabel("タイトル")
                if editingTitle {
                    ForEach(state.suggestions.prefix(5), id: \.self) { suggestion in
                        Button(suggestion, systemImage: "clock.arrow.circlepath") {
                            state.draft.title = suggestion
                            editingTitle = false
                        }
                    }
                }
            } header: {
                Text("タイトル")
            }

            Section {
                DatePicker("日付", selection: $state.draft.date, in: ...state.today, displayedComponents: .date)
                NumberFieldView("走行距離", value: $state.draft.odometer, unit: "km", isRequired: state.needsOdometer)
                NumberFieldView("金額", value: $state.draft.amount, unit: "円")
            }
            .keyboardType(.numberPad)

            Section("メモ") {
                TextField("メモ", text: $state.draft.memo, prompt: Text("作業の内容など"), axis: .vertical)
                    .accessibilityLabel("メモ")
                    .lineLimit(3...)
            }

            AttachmentsFormSectionView(title: "写真", attachments: $state.draft.photos, loader: state.photoLoader, data: state.data)

            Section {
                NumberFieldView("距離", value: $state.draft.interval.distance, unit: "km")
                NumberFieldView("期間", value: $state.draft.interval.months, unit: "か月")
            } header: {
                Text("次回の目安")
            } footer: {
                if state.lacksOdometer {
                    Text("距離の目安を使うには、今回の走行距離も必要です。")
                } else {
                    Text("定期的に交換するものに入れておくと、次の時期が車体情報に出ます。")
                }
            }
            .keyboardType(.numberPad)
        }
        .task(id: state.id) { if state.isNew { editingTitle = true } }
    }
}

#if DEBUG
#Preview {
    let dependencies = Dependencies.sample()
    MaintenanceFormView(state: MaintenanceFormViewState(dependencies, of: dependencies.vehicle.id))
}
#endif
