import OSLog
import SwiftUI

@main struct MyApp: App {
    @State private var store = Self.open()

    var body: some Scene {
        WindowGroup {
            if let store {
                HomeView(state: HomeViewState(
                    Dependencies(store: store, locator: LiveLocator(), stationFinder: MapKitStationFinder(), defaults: .standard)
                ))
            } else {
                UnreadableView { store = Self.open() }
            }
        }
    }

    /// 開けなければnil
    private static func open() -> RecordStore? {
        let process = ProcessInfo.processInfo
        do {
            #if DEBUG
            if process.arguments.contains("-create-cloudkit-schema") { try RecordStore.createCloudKitSchema() }
            // テストを動かしているときは、端末の記録を開かない
            if process.environment["XCTestBundlePath"] != nil { return try .inMemory() }
            #endif
            return try .onDevice()
        } catch {
            Logger().error("データベースを開けない: \(error)")
            return nil
        }
    }
}
