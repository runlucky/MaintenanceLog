import SwiftUI

/// 左に名前の付いた文字の入力欄
struct LabeledTextFieldView: View {
    let title: LocalizedStringKey
    @Binding var text: String
    let isRequired: Bool
    let axis: Axis

    init(_ title: LocalizedStringKey, text: Binding<String>, isRequired: Bool = false, axis: Axis = .horizontal) {
        self.title = title
        _text = text
        self.isRequired = isRequired
        self.axis = axis
    }

    var body: some View {
        LabeledContent(title) {
            TextField(title, text: $text, prompt: isRequired ? Text("必須") : Text("任意"), axis: axis)
                .multilineTextAlignment(.trailing)
        }
    }
}
