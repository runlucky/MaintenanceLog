import SwiftUI

/// 単位の付いた数字の入力欄
struct NumberFieldView<Format: ParseableFormatStyle>: View where Format.FormatOutput == String {
    let title: LocalizedStringKey
    let unit: LocalizedStringKey
    let isRequired: Bool
    @Binding var value: Format.FormatInput?
    let format: Format

    var body: some View {
        LabeledContent(title) {
            HStack(spacing: 4) {
                TextField(title, value: $value, format: format, prompt: isRequired ? Text("必須") : Text("任意"))
                    .multilineTextAlignment(.trailing)
                Text(unit)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

extension NumberFieldView where Format == GroupedInteger {
    init(_ title: LocalizedStringKey, value: Binding<Int?>, unit: LocalizedStringKey, isRequired: Bool = false) {
        self.init(title: title, unit: unit, isRequired: isRequired, value: value, format: GroupedInteger())
    }
}

extension NumberFieldView where Format == FloatingPointFormatStyle<Double> {
    init(_ title: LocalizedStringKey, value: Binding<Double?>, unit: LocalizedStringKey, isRequired: Bool = false) {
        self.init(title: title, unit: unit, isRequired: isRequired, value: value, format: .number.precision(.fractionLength(0...2)))
    }
}
