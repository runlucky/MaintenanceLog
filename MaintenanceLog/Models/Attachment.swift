import Foundation

/// 写真とPDF
nonisolated struct Attachment: Identifiable, Hashable, Sendable {
    enum Kind: String, Sendable { case photo, pdf }

    var id = UUID()
    var kind: Kind
    var fileName: String
    /// まだ保存していないときの中身。保存したものの中身は、表示するときに`RecordStore`から読む
    var newData: Data? = nil
}
