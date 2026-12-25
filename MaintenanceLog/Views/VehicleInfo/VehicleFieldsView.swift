import PhotosUI
import SwiftUI

/// 乗り物の写真を選ぶボタンと外すボタン
struct VehiclePhotoButtonsView: View {
    @Binding var photo: Attachment?
    let loader: AttachmentLoaderViewState
    @State private var picked: PhotosPickerItem? = nil
    @State private var confirming = false

    var body: some View {
        PhotosPicker(selection: $picked, matching: .images) { Label("写真を選ぶ", systemImage: "photo") }
            .disabled(loader.loading)
            .onChange(of: picked) {
                guard let item = picked else { return }
                picked = nil
                Task {
                    if let photo = await loader.photo(fileName: String(localized: "写真.heic"), { try await item.loadTransferable(type: Data.self) }) { self.photo = photo }
                }
            }
            .loadingFailureAlert(loader)
        if loader.loading {
            LabeledContent("読み込んでいます") { ProgressView() }
        }
        if photo != nil {
            Button("写真を外す", systemImage: "xmark", role: .destructive) { confirming = true }
                .listItemTint(.red)
                .confirmationDialog("写真を外しますか?", isPresented: $confirming, titleVisibility: .visible) {
                    Button("外す", role: .destructive) { photo = nil }
                }
        }
    }
}

struct VehicleNumbersSectionView: View {
    @Binding var frameNumber: String
    @Binding var plateNumber: String

    var body: some View {
        Section {
            LabeledTextFieldView("車台番号", text: $frameNumber)
                .textInputAutocapitalization(.characters)
            LabeledTextFieldView("ナンバー", text: $plateNumber)
        } header: {
            Text("車台番号とナンバー")
        } footer: {
            Text("法定点検の記録簿に使います。法律で必要なのは、250cc以下が車台番号、251cc以上がナンバーです。")
        }
        .autocorrectionDisabled()
    }
}
