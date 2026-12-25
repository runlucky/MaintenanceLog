import SwiftUI

/// 確かめてから記録を消し、画面を閉じるボタン
struct DeleteSectionView: View {
    var message: LocalizedStringKey? = nil
    let delete: () throws -> Void
    @State private var confirming = false
    @State private var failed = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Section {
            Button("記録を削除", role: .destructive) { confirming = true }
                .confirmationDialog("この記録を削除しますか?", isPresented: $confirming, titleVisibility: .visible) {
                    Button("削除", role: .destructive) {
                        do {
                            try delete()
                            dismiss()
                        } catch {
                            failed = true
                        }
                    }
                } message: {
                    if let message { Text(message) }
                }
                .alert("削除できませんでした", isPresented: $failed) {}
        }
    }
}

/// 開いているあいだに、ほかの端末で消された記録
struct DeletedRecordView: View {
    var body: some View {
        ContentUnavailableView("この記録は削除されています", systemImage: "trash")
    }
}
