import PhotosUI
import SwiftUI

/// 写真やPDFを足したり外したりする欄
struct AttachmentsFormSectionView: View {
    let title: LocalizedStringKey
    var allowsPDF = false
    @Binding var attachments: [Attachment]
    @Bindable var loader: AttachmentLoaderViewState
    let data: (Attachment) -> Data?
    @State private var picked: [PhotosPickerItem] = []
    @State private var importing = false
    @State private var removing: Attachment? = nil

    var body: some View {
        Section(title) {
            if !attachments.isEmpty {
                AttachmentStripView(attachments, data: data) { removing = $0 }
                    .alert("外しますか?", item: $removing) { attachment in
                        Button("外す", role: .destructive) { attachments.removeAll { $0.id == attachment.id } }
                    } message: {
                        Text($0.fileName)
                    }
            }
            PhotosPicker(selection: $picked, matching: .images) { Label("写真を追加", systemImage: "photo.badge.plus") }
                .disabled(loader.loading)
            if allowsPDF {
                Button("PDFを追加", systemImage: "doc.badge.plus") { importing = true }
                    .disabled(loader.loading)
                    .fileImporter(isPresented: $importing, allowedContentTypes: [.pdf], allowsMultipleSelection: true) { result in
                        guard case .success(let urls) = result else { return }
                        Task { for url in urls { if let pdf = await loader.pdf(url) { attachments.append(pdf) } } }
                    }
            }
            if loader.loading {
                LabeledContent("読み込んでいます") { ProgressView() }
            }
        }
        .onChange(of: picked) {
            let items = picked
            picked = []
            // `.task(id:)`だと、欄がスクロールで隠れたときに取り消され、戻ると同じ写真を最初から読み直す
            Task {
                for item in items {
                    let number = attachments.count { $0.kind == .photo } + 1
                    if let photo = await loader.photo(fileName: String(localized: "写真\(number).heic"), { try await item.loadTransferable(type: Data.self) }) {
                        attachments.append(photo)
                    }
                }
            }
        }
        .loadingFailureAlert(loader)
    }
}

extension View {
    func loadingFailureAlert(_ loader: AttachmentLoaderViewState) -> some View { modifier(LoadingFailureAlert(loader: loader)) }
}

private struct LoadingFailureAlert: ViewModifier {
    @Bindable var loader: AttachmentLoaderViewState

    func body(content: Content) -> some View {
        content.alert("追加できませんでした", item: $loader.failure) { _ in } message: { failure in
            switch failure {
            case .unreadable: Text("ファイルを読み込めませんでした。")
            case .tooLarge: Text("追加できるPDFは、50 MBまでです。")
            }
        }
    }
}
