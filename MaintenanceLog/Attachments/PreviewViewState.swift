import Foundation
import Observation

/// ファイルをプレビューで開く。開いているあいだだけ、中身を一時フォルダに書き出す
@Observable final class PreviewViewState {
    var selection: URL? = nil {
        didSet { if selection == nil { try? FileManager.default.removeItem(at: folder) } }
    }
    private(set) var urls: [URL] = []
    var failed = false
    private let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)

    /// 選んだ添付から始めて、ほかの添付にもめくれるようにする
    func open(_ id: Attachment.ID, among attachments: [Attachment], data: (Attachment) -> Data?) {
        let files = attachments.compactMap { attachment in
            write(data(attachment), to: folder.appending(path: attachment.id.uuidString), fileName: attachment.fileName).map { (id: attachment.id, url: $0) }
        }
        urls = files.map(\.url)
        selection = files.first { $0.id == id }?.url
        failed = selection == nil
    }

    func open(_ data: Data?, fileName: String) {
        selection = write(data, to: folder, fileName: fileName)
        urls = [selection].compactMap(\.self)
        failed = selection == nil
    }

    private func write(_ data: Data?, to folder: URL, fileName: String) -> URL? {
        guard let data else { return nil }
        let url = folder.appending(path: fileName)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try data.write(to: url)
            return url
        } catch {
            return nil
        }
    }
}
