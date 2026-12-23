import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers
@testable import MaintenanceLog

@Suite struct AttachmentsTests {
    /// 向きと撮影場所の付いたJPEG
    private func photo(width: Int = 4_000, height: Int = 3_000) throws -> Data {
        let context = try #require(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(destination, try #require(context.makeImage()), [
            kCGImagePropertyOrientation: 6,
            kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 35.7, kCGImagePropertyGPSLongitude: 139.7],
        ] as CFDictionary)
        #expect(CGImageDestinationFinalize(destination))
        return data as Data
    }

    @Test func 写真は向きを直して縮め撮影場所を残さない() async throws {
        let small = try #require(await PhotoShrinker().shrink(try photo()))
        let source = try #require(CGImageSourceCreateWithData(small as CFData, nil))
        let properties = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
        #expect(properties[kCGImagePropertyPixelWidth] as? Int == 2_250)
        #expect(properties[kCGImagePropertyPixelHeight] as? Int == 3_000)
        #expect(properties[kCGImagePropertyGPSDictionary] == nil)
    }

    @Test func 小さい写真は引き伸ばさない() async throws {
        let small = try #require(await PhotoShrinker().shrink(try photo(width: 400, height: 300)))
        let source = try #require(CGImageSourceCreateWithData(small as CFData, nil))
        let properties = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
        #expect(properties[kCGImagePropertyPixelHeight] as? Int == 400)
    }

    @Test func 表示する写真は枠の大きさまで縮める() async throws {
        let state = AttachmentImageViewState()
        await state.load(try photo(width: 400, height: 300), longSide: 100)
        let image = try #require(state.image)
        #expect(image.width == 75 && image.height == 100)

        await state.load(nil, longSide: 100)
        #expect(state.image == nil)
    }

    @Test func 選んだ写真を添付にする() async throws {
        let loader = AttachmentLoaderViewState()
        let data = try photo(width: 40, height: 30)
        let photo = try #require(await loader.photo(fileName: "写真1.heic") { data })
        #expect(photo.fileName == "写真1.heic")
        #expect(photo.newData != nil)
        #expect(loader.failure == nil && !loader.loading)
    }

    @Test func 読めない写真とPDFは足さずに知らせる() async {
        let loader = AttachmentLoaderViewState()
        #expect(await loader.photo(fileName: "写真1.heic") { Data([1, 2, 3]) } == nil)
        #expect(loader.failure == .unreadable)
        loader.failure = nil
        #expect(await loader.pdf(URL.temporaryDirectory.appending(path: "ない.pdf")) == nil)
        #expect(loader.failure == .unreadable)
    }

    @Test func プレビューを閉じると一時ファイルを消す() throws {
        let attachments = [Attachment(kind: .photo, fileName: "写真.heic"), Attachment(kind: .photo, fileName: "写真.heic")]
        let preview = PreviewViewState()
        preview.open(attachments[1].id, among: attachments) { Data([$0 == attachments[0] ? 1 : 2]) }
        let url = try #require(preview.selection)
        #expect(preview.urls.count == 2)
        #expect(try Data(contentsOf: url) == Data([2]))

        preview.selection = nil
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func 中身がなければプレビューを開かずに知らせる() {
        let preview = PreviewViewState()
        let photo = Attachment(kind: .photo, fileName: "写真.heic")
        preview.open(photo.id, among: [photo]) { _ in nil }
        #expect(preview.selection == nil)
        #expect(preview.failed)
    }
}
