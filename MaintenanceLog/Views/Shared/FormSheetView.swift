import SwiftUI

/// 入力画面の外枠
struct FormSheetView<Buttons: ViewModifier, Content: View>: View {
    let title: LocalizedStringKey
    let vehicleName: String
    let buttons: Buttons
    let content: Content

    init(_ title: LocalizedStringKey, vehicleName: String, _ buttons: Buttons, @ViewBuilder content: () -> Content) {
        self.title = title
        self.vehicleName = vehicleName
        self.buttons = buttons
        self.content = content()
    }

    var body: some View {
        NavigationStack {
            Form { content }
                .scrollDismissesKeyboard(.immediately)
                .navigationTitle(title)
                .navigationSubtitle(vehicleName)
                .navigationBarTitleDisplayMode(.inline)
                .modifier(buttons)
        }
    }
}

/// 「閉じる」のボタン。必須の項目がそろっていれば、閉じるときに保存する
struct SaveOnClose<Draft: Equatable, Value: Equatable>: ViewModifier {
    @Bindable var autosave: AutosaveViewState<Draft, Value>
    var loading = false
    @State private var discarding = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("閉じる", role: .close, action: close)
                        .disabled(loading)
                        .confirmationDialog("入力した内容を破棄しますか?", isPresented: $discarding, titleVisibility: .visible) {
                            Button("破棄", role: .destructive) { dismiss() }
                        } message: {
                            Text("必須の項目が空か、正しくない値があるので、保存できません。")
                        }
                }
            }
            .onChange(of: scenePhase) { autosave.save() }
            .savingFailureAlert($autosave.failed) { dismiss() }
            .interactiveDismissDisabled(autosave.isEdited || loading)
    }

    private func close() {
        if autosave.isEdited, autosave.value == nil {
            discarding = true
        } else {
            autosave.save()
            if !autosave.failed { dismiss() }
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
    /// `discard`を渡すと、保存をあきらめて閉じることもできる
    func savingFailureAlert(_ failed: Binding<Bool>, discard: (() -> Void)? = nil) -> some View {
        alert("保存できませんでした", isPresented: failed) {
            if let discard {
                Button("破棄", role: .destructive, action: discard)
                Button("直す", role: .cancel) {}
            }
        } message: {
            Text("端末の空き容量が足りないか、この乗り物がほかの端末で削除された可能性があります。")
        }
    }
}
