import CoreLocation

/// 端末の位置情報。十分に正確になるか、10秒たったら測るのをやめる
struct LiveLocator: Locator {
    func locations() -> AsyncThrowingStream<Location, any Error> {
        AsyncThrowingStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            let measuring = Task {
                do {
                    let session = CLServiceSession(authorization: .whenInUse)
                    defer { session.invalidate() }
                    for try await diagnostic in session.diagnostics where !diagnostic.authorizationRequestInProgress {
                        guard !diagnostic.authorizationDenied else { throw LocatorFailure.denied }
                        break
                    }

                    let timer = Task {
                        try await Task.sleep(for: .seconds(10))
                        continuation.finish()
                    }
                    defer { timer.cancel() }
                    var accuracy = Double.infinity
                    for try await update in CLLocationUpdate.liveUpdates() {
                        guard !update.accuracyLimited else { throw LocatorFailure.approximate }
                        guard let location = update.location, -10 <= location.timestamp.timeIntervalSinceNow,
                              (0..<accuracy).contains(location.horizontalAccuracy) else { continue }
                        accuracy = location.horizontalAccuracy
                        let coordinate = Coordinate(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude)
                        continuation.yield(Location(coordinate: coordinate, accuracy: accuracy))
                        if accuracy <= 20 { break }
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in measuring.cancel() }
        }
    }
}
