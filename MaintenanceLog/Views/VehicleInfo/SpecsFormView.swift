import SwiftUI

struct SpecsFormView: View {
    @Bindable var state: SpecsFormViewState
    @FocusState private var focus: Spec.ID?

    var body: some View {
        FormSheetView("覚え書き", vehicleName: state.vehicleName, SaveOrCancel(state: state)) {
            Section {
                ForEach($state.draft) { $spec in
                    VStack(alignment: .leading) {
                        TextField("項目名", text: $spec.name)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .focused($focus, equals: spec.id)
                            .accessibilityLabel("項目名")
                        TextField("値", text: $spec.value, prompt: Text("未記入"), axis: .vertical)
                            .accessibilityLabel(spec.name.isEmpty ? Text("値") : Text(spec.name))
                    }
                }
                .onDelete { state.draft.remove(atOffsets: $0) }
                .onMove { state.draft.move(fromOffsets: $0, toOffset: $1) }
                Button("項目を追加", systemImage: "plus") {
                    state.add()
                    focus = state.draft.last?.id
                }
            } footer: {
                Text("左へスワイプすると削除、長押しして動かすと並べ替えができます。")
            }
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = Dependencies.sample()
    SpecsFormView(state: SpecsFormViewState(dependencies, of: dependencies.vehicle.id))
}
#endif
