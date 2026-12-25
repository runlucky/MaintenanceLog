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

    private func properties(_ data: Data) throws -> [CFString: Any] {
        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        return try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
    }

    // MARK: 縮小

    @Test func 写真は向きを直して縮め撮影場所を残さない() async throws {
        // arrange
        let original = try photo()

        // act
        let small = try #require(await PhotoShrinker().shrink(original))

        // assert
        let properties = try properties(small)
        #expect(properties[kCGImagePropertyPixelWidth] as? Int == 2_250)
        #expect(properties[kCGImagePropertyPixelHeight] as? Int == 3_000)
        #expect(properties[kCGImagePropertyGPSDictionary] == nil)
    }

    @Test func 小さい写真は引き伸ばさない() async throws {
        // arrange
        let original = try photo(width: 400, height: 300)

        // act
        let small = try #require(await PhotoShrinker().shrink(original))

        // assert
        #expect(try properties(small)[kCGImagePropertyPixelHeight] as? Int == 400)
    }

    // MARK: 表示

    @Test func 表示する写真は枠の大きさまで縮める() async throws {
        // arrange
        let state = AttachmentImageViewState()
        let original = try photo(width: 400, height: 300)

        // act
        await state.load(original, longSide: 100)

        // assert
        let image = try #require(state.image)
        #expect(image.width == 75 && image.height == 100)
    }

    @Test func 写真がなくなったら表示も消す() async throws {
        // arrange
        let state = AttachmentImageViewState()
        await state.load(try photo(width: 400, height: 300), longSide: 100)

        // act
        await state.load(nil, longSide: 100)

        // assert
        #expect(state.image == nil)
    }

    // MARK: 読み込み

    @Test func 選んだ写真を添付にする() async throws {
        // arrange
        let loader = AttachmentLoaderViewState()
        let data = try photo(width: 40, height: 30)

        // act
        let photo = try #require(await loader.photo(fileName: "写真1.heic") { data })

        // assert
        #expect(photo.fileName == "写真1.heic")
        #expect(photo.newData != nil)
        #expect(loader.failure == nil && !loader.loading)
    }

    @Test func 読めない写真は足さずに知らせる() async {
        // arrange
        let loader = AttachmentLoaderViewState()

        // act
        let photo = await loader.photo(fileName: "写真1.heic") { Data([1, 2, 3]) }

        // assert
        #expect(photo == nil)
        #expect(loader.failure == .unreadable)
    }

    @Test func 読めないPDFは足さずに知らせる() async {
        // arrange
        let loader = AttachmentLoaderViewState()

        // act
        let pdf = await loader.pdf(URL.temporaryDirectory.appending(path: "ない.pdf"))

        // assert
        #expect(pdf == nil)
        #expect(loader.failure == .unreadable)
    }

    // MARK: プレビュー

    @Test func 名前が同じでも選んだ写真のプレビューを開く() throws {
        // arrange
        let attachments = [Attachment(kind: .photo, fileName: "写真.heic"), Attachment(kind: .photo, fileName: "写真.heic")]
        let preview = PreviewViewState()

        // act
        preview.open(attachments[1].id, among: attachments) { Data([$0 == attachments[0] ? 1 : 2]) }

        // assert
        let url = try #require(preview.selection)
        #expect(preview.urls.count == 2)
        #expect(try Data(contentsOf: url) == Data([2]))
    }

    @Test func プレビューを閉じると一時ファイルを消す() throws {
        // arrange
        let photo = Attachment(kind: .photo, fileName: "写真.heic")
        let preview = PreviewViewState()
        preview.open(photo.id, among: [photo]) { _ in Data([1]) }
        let url = try #require(preview.selection)
        try #require(FileManager.default.fileExists(atPath: url.path))

        // act
        preview.selection = nil

        // assert
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func 中身がなければプレビューを開かずに知らせる() {
        // arrange
        let photo = Attachment(kind: .photo, fileName: "写真.heic")
        let preview = PreviewViewState()

        // act
        preview.open(photo.id, among: [photo]) { _ in nil }

        // assert
        #expect(preview.selection == nil)
        #expect(preview.failed)
    }
}
