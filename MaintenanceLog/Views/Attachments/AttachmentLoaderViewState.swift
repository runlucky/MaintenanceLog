import Foundation
import Observation

/// 選んだ写真やPDFを読み込んで、添付にする
@Observable final class AttachmentLoaderViewState {
    enum Failure { case unreadable, tooLarge }

    private(set) var loading = false
    var failure: Failure? = nil

    func photo(fileName: String, _ load: () async throws -> Data?) async -> Attachment? {
        loading = true
        defer { loading = false }
        guard let original = try? await load(), let data = await PhotoShrinker().shrink(original) else {
            failure = .unreadable
            return nil
        }
        return Attachment(kind: .photo, fileName: fileName, newData: data)
    }

    func pdf(_ url: URL) async -> Attachment? {
        loading = true
        defer { loading = false }
        guard let data = try? await read(url) else {
            failure = .unreadable
            return nil
        }
        // 大きすぎるファイルは、iCloudで同期できない
        guard data.count <= 50_000_000 else {
            failure = .tooLarge
            return nil
        }
        return Attachment(kind: .pdf, fileName: url.lastPathComponent, newData: data)
    }

    /// iCloud Driveにあるファイルは、読むときにダウンロードするので時間がかかる
    @concurrent private nonisolated func read(_ url: URL) async throws -> Data {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        return try Data(contentsOf: url)
    }
}
