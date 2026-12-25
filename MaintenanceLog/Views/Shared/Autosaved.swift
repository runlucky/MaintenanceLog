import SwiftUI

extension View {
    /// 画面を離れるときと、アプリを裏に回すときにも保存する
    func autosaved<Draft, Value>(_ autosave: AutosaveViewState<Draft, Value>) -> some View { modifier(Autosaved(autosave: autosave)) }
}

private struct Autosaved<Draft: Equatable, Value: Equatable>: ViewModifier {
    @Bindable var autosave: AutosaveViewState<Draft, Value>
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            // 一覧の中に出すと、入力している欄の位置がずれる
            .safeAreaInset(edge: .bottom) {
                if autosave.value == nil {
                    Label("必須の項目が空か、正しくない値があります。直すまでは、前の内容が残ります。", systemImage: "exclamationmark.triangle")
                        .font(.subheadline)
                        .padding()
                        .glassEffect(in: .rect(cornerRadius: 20))
                        .padding()
                }
            }
            .onChange(of: scenePhase) { autosave.save() }
            .onDisappear { autosave.save() }
            .savingFailureAlert($autosave.failed)
    }
}
