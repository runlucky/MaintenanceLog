import Foundation
@testable import MaintenanceLog

struct FakeLocator: Locator {
    var values = [Location(coordinate: Coordinate(latitude: 35.78, longitude: 139.27), accuracy: 10)]
    var failure: (any Error)? = nil

    func locations() -> AsyncThrowingStream<Location, any Error> {
        AsyncThrowingStream { continuation in
            for location in values { continuation.yield(location) }
            continuation.finish(throwing: failure)
        }
    }
}

struct FakeStationFinder: StationFinder {
    var result: Result<[Station], any Error> = .success([])

    func stations(near coordinate: Coordinate) async throws -> [Station] { try result.get() }
}

extension Dependencies {
    static func test(locator: FakeLocator = FakeLocator(), stationFinder: FakeStationFinder = FakeStationFinder(), defaults: UserDefaults? = nil, now: Date = day(0)) throws -> Dependencies {
        Dependencies(
            store: try .inMemory(), locator: locator, stationFinder: stationFinder,
            defaults: defaults, now: { now }
        )
    }
}

extension UserDefaults {
    /// 前に動かしたテストの値が残っていない保存場所
    static func empty(_ name: String = #function) -> UserDefaults {
        let defaults = UserDefaults(suiteName: "MaintenanceLogTests.\(name)")!
        defaults.removePersistentDomain(forName: "MaintenanceLogTests.\(name)")
        return defaults
    }
}

/// 2026年12月23日の12時から数えた日
func day(_ number: Int) -> Date {
    Calendar(identifier: .gregorian).date(from: DateComponents(year: 2026, month: 12, day: 23 + number, hour: 12))!
}

extension Attachment {
    /// 保存したあとに読み出したもの
    var stored: Attachment { Attachment(id: id, kind: kind, fileName: fileName) }
}
