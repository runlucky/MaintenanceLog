import QuickLook
import SwiftUI

/// 横に並べた添付。タップするとプレビューで開く
struct AttachmentStripView: View {
    let attachments: [Attachment]
    let data: (Attachment) -> Data?
    let remove: ((Attachment) -> Void)?
    @State private var preview = PreviewViewState()

    init(_ attachments: [Attachment], data: @escaping (Attachment) -> Data?, remove: ((Attachment) -> Void)? = nil) {
        self.attachments = attachments
        self.data = data
        self.remove = remove
    }

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 12) {
                ForEach(attachments) { attachment in
                    Button { preview.open(attachment.id, among: attachments, data: data) } label: {
                        AttachmentThumbnailView(attachment: attachment, data: data)
                    }
                    .accessibilityLabel(attachment.fileName)
                    .overlay(alignment: .topTrailing) {
                        if let remove {
                            Button("\(attachment.fileName)を外す", systemImage: "xmark.circle.fill") { remove(attachment) }
                                .labelStyle(.iconOnly)
                                .font(.title2)
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(.white, .black.opacity(0.6))
                                .padding(4)
                        }
                    }
                }
            }
            .buttonStyle(.plain)
            .padding(.vertical, 4)
        }
        .scrollIndicators(.hidden)
        .frame(height: 112)
        .filePreview(preview)
    }
}

private struct AttachmentThumbnailView: View {
    let attachment: Attachment
    let data: (Attachment) -> Data?

    var body: some View {
        Group {
            switch attachment.kind {
            case .photo:
                AttachmentImageView(attachment, data: data)
            case .pdf:
                VStack {
                    Image(systemName: "text.document").font(.title)
                    Text(attachment.fileName).font(.caption).lineLimit(2)
                }
                .padding(8)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.quaternary)
            }
        }
        .frame(width: 104, height: 104)
        .clipShape(.rect(cornerRadius: 12))
        .contentShape(.rect)
    }
}

extension View {
    func filePreview(_ state: PreviewViewState) -> some View { modifier(FilePreview(state: state)) }
}

private struct FilePreview: ViewModifier {
    @Bindable var state: PreviewViewState

    func body(content: Content) -> some View {
        content
            .quickLookPreview($state.selection, in: state.urls)
            .alert("開けませんでした", isPresented: $state.failed) {} message: {
                Text("端末の空き容量を確かめて、もう一度試してください。")
            }
    }
}
