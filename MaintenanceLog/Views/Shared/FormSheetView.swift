import SwiftUI

/// 入力画面の外枠
struct FormSheetView<ViewState: FormViewState, Content: View>: View {
    let title: LocalizedStringKey
    let vehicleName: String
    let state: ViewState
    let content: Content

    init(_ title: LocalizedStringKey, vehicleName: String, _ state: ViewState, @ViewBuilder content: () -> Content) {
        self.title = title
        self.vehicleName = vehicleName
        self.state = state
        self.content = content()
    }

    var body: some View {
        NavigationStack {
            Form { content }
                .scrollDismissesKeyboard(.immediately)
                .navigationTitle(title)
                .navigationSubtitle(vehicleName)
                .navigationBarTitleDisplayMode(.inline)
                .modifier(SaveOrCancel(state: state))
        }
    }
}

/// 「キャンセル」と「保存」のボタン。保存できたら閉じる
struct SaveOrCancel<ViewState: FormViewState>: ViewModifier {
    let state: ViewState
    @State private var discarding = false
    @State private var conflict: OdometerConflict? = nil
    @State private var failed = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.isPresented) private var isPresented

    func body(content: Content) -> some View {
        content
            .toolbar {
                if isPresented {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("キャンセル", role: .cancel) { if state.isEdited { discarding = true } else { dismiss() } }
                            .confirmationDialog("入力した内容を破棄しますか?", isPresented: $discarding, titleVisibility: .visible) {
                                Button("破棄", role: .destructive) { dismiss() }
                            }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存", role: .confirm) {
                        conflict = state.conflict
                        if conflict == nil { save() }
                    }
                    .disabled(!state.canSave)
                }
            }
            .alert("走行距離がほかの記録と食い違っています", item: $conflict) { _ in
                Button("このまま保存", action: save)
                Button("直す", role: .cancel) {}
            } message: {
                Text($0.message)
            }
            .savingFailureAlert($failed)
            .interactiveDismissDisabled(state.isEdited)
    }

    private func save() {
        do {
            try state.save()
            if isPresented { dismiss() }
        } catch {
            failed = true
        }
    }
}

extension View {
    func savingFailureAlert(_ failed: Binding<Bool>) -> some View {
        alert("保存できませんでした", isPresented: failed) {} message: {
            Text("端末の空き容量が足りないか、この乗り物がほかの端末で削除された可能性があります。")
        }
    }
}
