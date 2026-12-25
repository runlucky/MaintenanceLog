import Foundation

/// ガソリンスタンド
nonisolated struct Station: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    /// 探した場所からの距離(m)
    let distance: Double
}

protocol StationFinder {
    /// 近い順
    func stations(near coordinate: Coordinate) async throws -> [Station]
}
