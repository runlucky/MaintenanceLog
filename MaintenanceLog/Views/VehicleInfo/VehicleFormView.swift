import PhotosUI
import SwiftUI

struct VehicleFormView: View {
    @Bindable var state: VehicleFormViewState
    @Environment(\.isPresented) private var isPresented

    var body: some View {
        FormSheetView(state.isNew ? "乗り物を登録" : "乗り物を編集", vehicleName: "", SaveOrCancel(state: state)) {
            Section {
                LabeledTextFieldView("名前", text: $state.draft.name, isRequired: true)
                Picker("種類", selection: $state.draft.kind) {
                    if state.draft.kind == nil { Text("選んでください").tag(VehicleKind?.none) }
                    ForEach(VehicleKind.allCases, id: \.self) { Label($0.title, systemImage: $0.systemImage).tag(Optional($0)) }
                }
            } footer: {
                if !isPresented {
                    Text("ほかの端末で記録を付けているときは、iCloudから届くまで少し待ってください。届くと、一覧に変わります。")
                }
            }

            PhotoSectionView(photo: $state.draft.photo, loader: state.photoLoader, data: state.data)

            if state.draft.kind?.recordKinds.contains(.inspection) == true {
                Section {
                    LabeledTextFieldView("車台番号", text: $state.draft.frameNumber)
                        .textInputAutocapitalization(.characters)
                    LabeledTextFieldView("ナンバー", text: $state.draft.plateNumber)
                } header: {
                    Text("車台番号とナンバー")
                } footer: {
                    Text("法定点検の記録簿に使います。法律で必要なのは、250cc以下が車台番号、251cc以上がナンバーです。")
                }
                .autocorrectionDisabled()
            }
        }
    }
}

private struct PhotoSectionView: View {
    @Binding var photo: Attachment?
    @Bindable var loader: AttachmentLoaderViewState
    let data: (Attachment) -> Data?
    @State private var picked: PhotosPickerItem? = nil

    var body: some View {
        Section("写真") {
            if let photo {
                AttachmentImageView(photo, data: data)
                    .frame(maxWidth: .infinity)
                    .frame(height: 200)
                    .listRowInsets(EdgeInsets())
                Button("写真を外す", role: .destructive) { self.photo = nil }
            }
            PhotosPicker(selection: $picked, matching: .images) { Label("写真を選ぶ", systemImage: "photo") }
                .disabled(loader.loading)
            if loader.loading {
                LabeledContent("読み込んでいます") { ProgressView() }
            }
        }
        .onChange(of: picked) {
            guard let item = picked else { return }
            picked = nil
            Task {
                if let photo = await loader.photo(fileName: String(localized: "写真.heic"), { try await item.loadTransferable(type: Data.self) }) { self.photo = photo }
            }
        }
        .loadingFailureAlert(loader)
    }
}
