import CoreGraphics
import Foundation
import Observation

/// 写真を、表示する大きさに縮めて読み込む
@Observable final class AttachmentImageViewState {
    private(set) var image: CGImage? = nil

    func load(_ data: Data?, longSide: Int) async {
        guard let data else { return image = nil }
        image = await PhotoShrinker().thumbnail(data, longSide: longSide)
    }
}
