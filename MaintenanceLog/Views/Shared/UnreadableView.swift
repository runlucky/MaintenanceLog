import SwiftUI

/// データベースを開けないか、読めないとき
struct UnreadableView: View {
    let retry: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("記録を読み込めませんでした", systemImage: "externaldrive.badge.exclamationmark")
        } description: {
            Text("端末の空き容量を確かめて、もう一度試してください。")
        } actions: {
            Button("もう一度試す", action: retry)
        }
    }
}
