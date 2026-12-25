import Foundation

/// 端末やデータベースなど、画面の外にあるもの
struct Dependencies {
    let store: RecordStore
    let locator: any Locator
    let stationFinder: any StationFinder
    /// 選んだ乗り物などを覚えておく場所。nilなら覚えない
    let defaults: UserDefaults?
    var now: () -> Date = { .now }
}
