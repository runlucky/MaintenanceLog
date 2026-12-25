import SwiftUI

/// 点検方法を読みながら、1項目ずつ結果を選ぶ
struct InspectionItemView: View {
    @State private var state: InspectionItemViewState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var textSize

    init(state: InspectionItemViewState) { self.state = state }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                MethodTextView(item: state.item)
                if !state.item.omissions.isEmpty { OmissionTextView(item: state.item, previous: state.previous, canOmit: state.canOmit) }
                if 1 < state.group.count {
                    Button("この箇所の\(state.group.count)項目をすべて該当なしにする") { withAnimation { state.markGroupNotApplicable() } }
                        .font(.subheadline)
                }
                if textSize.isAccessibilitySize { ResultButtonsView(state: state) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
        .id(state.item.id)
        .transition(.push(from: .trailing))
        .safeAreaBar(edge: .bottom) {
            if !textSize.isAccessibilitySize { ResultButtonsView(state: state).padding() }
        }
        .navigationTitle("\(state.number) / \(state.count)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("前の項目", systemImage: "arrow.uturn.backward") { withAnimation { state.goBack() } }
                .disabled(!state.canGoBack)
        }
        .sensoryFeedback(.selection, trigger: state.item.id)
        .onChange(of: state.isFinished) { dismiss() }
    }
}

private struct MethodTextView: View {
    let item: InspectionItem

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading) {
                if item.heading != item.device {
                    JapaneseTextView(item.device)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                JapaneseTextView(item.heading)
                    .font(.headline)
                JapaneseTextView(item.name)
                    .font(.title2.bold())
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            ForEach(item.methods, id: \.self) { method in
                JapaneseTextView(method.text)
                ForEach(method.details, id: \.self) { detail in
                    Label { JapaneseTextView(detail) } icon: { Image(systemName: "circle.fill").font(.system(size: 5)) }
                }
            }
            if item.isForGasFuel {
                Text("CNG、LNG、圧縮水素で走る車だけの項目です。ほかの車では「該当なし」を選びます。")
                    .font(.subheadline)
            }
            if item.methods.contains(where: { $0.text.contains("規定") }) {
                Text("「規定」は、メーカーが決めた方法や値のことです。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct OmissionTextView: View {
    let item: InspectionItem
    let previous: InspectionItemViewState.Previous?
    let canOmit: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("省略できるとき")
                .font(.headline)
            if item.omissions.contains(.sparkPlug) {
                Text("白金プラグかイリジウムプラグが付いているとき。")
            }
            if item.omissions.contains(.distance) {
                Text("前回の点検からの走行距離が、1年あたり1,500 km以下のとき。前回この項目を点検しなかったとき(省略したときも)は、省略できません。")
                if let previous { PreviousTextView(previous: previous) } else { Text("前回の記録はありません。").foregroundStyle(.secondary) }
            }
            if !canOmit {
                Label("前回省略したので、今回は省略できません", systemImage: "exclamationmark.circle")
            }
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 12))
    }
}

private struct PreviousTextView: View {
    let previous: InspectionItemViewState.Previous

    var body: some View {
        VStack(alignment: .leading) {
            Text("前回 \(previous.date, format: .dateTime.year().month().day())")
            if let odometer = previous.odometer { Text("\(odometer) km") }
            if let yearlyDistance = previous.yearlyDistance { Text("1年あたり約\(yearlyDistance, format: .number.precision(.fractionLength(0))) km") }
        }
        .foregroundStyle(.secondary)
    }
}

private struct ResultButtonsView: View {
    @Bindable var state: InspectionItemViewState
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(spacing: 8) {
            ResultButtonView(title: InspectionResult.good.title, symbol: InspectionResult.good.symbol, isOn: $state[.good])
                .controlSize(.large)
            LazyVGrid(columns: Array(repeating: GridItem(), count: textSize.isAccessibilitySize ? 1 : 3)) {
                ForEach(ServiceAction.allCases, id: \.self) { action in
                    ResultButtonView(title: String(localized: action.title), symbol: action.symbol, isOn: $state[action])
                }
                ResultButtonView(title: InspectionResult.notApplicable.title, isOn: $state[.notApplicable])
                ResultButtonView(title: InspectionResult.omitted.title, isOn: $state[.omitted])
                    .disabled(!state.canOmit)
                Button { withAnimation { state.goForward() } } label: {
                    Text("次へ \(Image(systemName: "chevron.forward"))").frame(maxWidth: .infinity)
                }
            }
        }
    }
}

/// 選んでいるあいだ、塗りつぶされるボタン
private struct ResultButtonView: View {
    let title: String
    var symbol = ""
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn.animation()) {
            HStack {
                if !symbol.isEmpty { Text(verbatim: symbol).accessibilityHidden(true) }
                Text(title)
            }
            .frame(maxWidth: .infinity)
        }
        .toggleStyle(.button)
        .buttonStyle(.borderedProminent)
        .background(.fill.tertiary, in: .capsule)
    }
}

#if DEBUG
#Preview {
    let dependencies = Dependencies.sample()
    NavigationStack {
        InspectionItemView(state: InspectionFormViewState(dependencies, of: dependencies.vehicle.id).item("wheel.tire.condition"))
    }
}
#endif
