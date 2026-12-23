import SwiftUI

/// 枠いっぱいに出す写真。枠の大きさに合わせて縮めて読み込む
struct AttachmentImageView: View {
    let attachment: Attachment
    let data: (Attachment) -> Data?
    @State private var state = AttachmentImageViewState()
    @Environment(\.displayScale) private var scale

    init(_ attachment: Attachment, data: @escaping (Attachment) -> Data?) {
        self.attachment = attachment
        self.data = data
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Rectangle().fill(.quaternary)
                if let image = state.image { Image(decorative: image, scale: scale).resizable().scaledToFill() }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipped()
            .task(id: attachment.id) {
                // 枠と縦横比の違う写真を広げても、ぼけないようにする
                await state.load(data(attachment), longSide: Int(max(geometry.size.width, geometry.size.height) * scale * 1.5))
            }
        }
    }
}
