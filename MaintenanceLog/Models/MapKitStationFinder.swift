import CoreLocation
import MapKit

struct MapKitStationFinder: StationFinder {
    func stations(near coordinate: Coordinate) async throws -> [Station] {
        let here = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        let request = MKLocalPointsOfInterestRequest(center: here.coordinate, radius: 500)
        request.pointOfInterestFilter = MKPointOfInterestFilter(including: [.gasStation])
        do {
            return try await MKLocalSearch(request: request).start().mapItems
                .compactMap { item in
                    item.name.map { Station(id: item.identifier?.rawValue ?? $0, name: $0, distance: item.location.distance(from: here)) }
                }
                .sorted { $0.distance < $1.distance }
        } catch let error as MKError where error.code == .placemarkNotFound {
            return []
        }
    }
}
