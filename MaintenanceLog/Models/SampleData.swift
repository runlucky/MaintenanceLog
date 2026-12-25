#if DEBUG
import Foundation

// プレビュー用の、メモリ上だけのデータ

extension Dependencies {
    /// まだ何も登録していない状態
    static func empty() -> Dependencies {
        Dependencies(store: try! .inMemory(), locator: SampleLocator(), stationFinder: SampleStationFinder(), defaults: nil)
    }

    /// バイクと自転車の記録が2年分ほど入った状態
    static func sample(now: Date = .now) -> Dependencies {
        let dependencies = empty()
        let store = dependencies.store
        let calendar = Calendar(identifier: .gregorian)
        func days(_ value: Int) -> Date { calendar.date(byAdding: .day, value: -value, to: now)! }

        let bike = Vehicle(name: "CB150R", kind: .motorcycle, frameNumber: "KC40-1000000", plateNumber: "多摩 さ 12-34")
        try! store.save(bike)
        try! store.save([Spec(name: "空気圧(前)", value: "200 kPa"), Spec(name: "空気圧(後)", value: "225 kPa"), Spec(name: "オイルグレード", value: "10W-30 MA")], of: bike.id)

        var odometer = 3_120
        for (index, day) in stride(from: 720, through: 4, by: -14).enumerated() {
            let distance = [248, 265, 231, 274, 256, 289, 243][index % 7]
            let season = sin(Double(day) / 365 * 2 * .pi) * 3
            let liters = Double(distance) / (41 + season + [0.8, -1.4, 0.3, 2.1, -0.9][index % 5])
            odometer += distance
            try! store.save(Refueling(
                date: days(day), odometer: odometer, liters: (liters * 100).rounded() / 100, fuelType: .regular,
                amount: Int(liters * 172), station: ["ENEOS 青梅街道SS", "出光 新町", "コスモ石油 河辺"][index % 3]
            ), of: bike.id)
        }

        try! store.save(Maintenance(date: days(610), title: "オイル交換", odometer: 5_200, amount: 2_800, interval: ServiceInterval(distance: 3_000, months: 6)), of: bike.id)
        try! store.save(Maintenance(date: days(400), title: "自動車税", amount: 3_600), of: bike.id)
        try! store.save(Maintenance(date: days(230), title: "自賠責保険(3年)", amount: 10_160), of: bike.id)
        try! store.save(Maintenance(date: days(190), title: "リアタイヤ交換", odometer: 13_100, memo: "PILOT STREET 2 140/70-17\nバルブも交換", amount: 18_700, interval: ServiceInterval(distance: 12_000)), of: bike.id)
        try! store.save(Maintenance(date: days(95), title: "オイル交換", odometer: 14_700, memo: "10W-30 1.1L、フィルターも交換", amount: 3_400, interval: ServiceInterval(distance: 3_000, months: 6)), of: bike.id)

        let results = InspectionItem.all.filter { !$0.isTwoYearOnly }.map { ($0.id, $0.isForGasFuel ? InspectionResult.notApplicable : .good) }
        try! store.save(Inspection(
            kind: .oneYear, date: days(340), odometer: 10_400, frameNumber: bike.frameNumber, plateNumber: bike.plateNumber,
            results: Dictionary(uniqueKeysWithValues: results).merging(["brake.pad.wear": .serviced([.replaced, .cleaned])]) { $1 },
            inspector: Performer(isOwner: false, name: "見本モータース", address: "東京都見本市見本町1-2-3"),
            summary: "フロントのブレーキ・パッドを交換(残り1.2 mm)。キャリパを清掃。", servicedOn: days(340), amount: 14_300, isCompleted: true
        ), of: bike.id)

        let bicycle = Vehicle(name: "通勤の自転車", kind: .bicycle)
        try! store.save(bicycle)
        try! store.save(Maintenance(date: days(20), title: "チェーン交換", amount: 2_200), of: bicycle.id)
        return dependencies
    }

    /// 最初に登録した乗り物
    var vehicle: Vehicle { try! store.vehicles[0] }
}

private struct SampleLocator: Locator {
    func locations() -> AsyncThrowingStream<Location, any Error> {
        AsyncThrowingStream { continuation in
            continuation.yield(Location(coordinate: Coordinate(latitude: 35.7885, longitude: 139.2720), accuracy: 12))
            continuation.finish()
        }
    }
}

private struct SampleStationFinder: StationFinder {
    func stations(near coordinate: Coordinate) async throws -> [Station] {
        [
            Station(id: "a", name: "ENEOS 青梅街道SS", distance: 24),
            Station(id: "b", name: "出光 新町", distance: 180),
        ]
    }
}
#endif
