import Foundation
import ImageIO
import UniformTypeIdentifiers

nonisolated struct PhotoShrinker: Sendable {
    /// 向きを直して長辺を3,000pxまで縮め、撮影場所などの情報を含まないHEICにする。画像として読めなければnil
    @concurrent func shrink(_ data: Data) async -> Data? {
        guard let image = image(from: data, longSide: 3_000) else { return nil }
        let result = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(result, UTType.heic.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.8] as CFDictionary)
        return CGImageDestinationFinalize(destination) ? result as Data : nil
    }

    @concurrent func thumbnail(_ data: Data, longSide: Int) async -> CGImage? { image(from: data, longSide: longSide) }

    private func image(from data: Data, longSide: Int) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: longSide,
        ] as CFDictionary)
    }
}
