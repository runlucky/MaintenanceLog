import SwiftUI

/// 乗り物の登録
struct VehicleFormView: View {
    @Bindable var state: VehicleFormViewState
    @Environment(\.isPresented) private var isPresented

    var body: some View {
        FormSheetView("乗り物を登録", vehicleName: "", SaveOrCancel(state: state)) {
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

            Section("写真") {
                if let photo = state.draft.photo {
                    AttachmentImageView(photo) { $0.newData }
                        .frame(maxWidth: .infinity)
                        .frame(height: 200)
                        .listRowInsets(EdgeInsets())
                }
                VehiclePhotoButtonsView(photo: $state.draft.photo, loader: state.photoLoader)
            }

            if state.draft.kind?.recordKinds.contains(.inspection) == true {
                VehicleNumbersSectionView(frameNumber: $state.draft.frameNumber, plateNumber: $state.draft.plateNumber)
            }
        }
    }
}
