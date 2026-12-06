import CoreLocation

/// A latitude/longitude pair that is Codable and Sendable, unlike `CLLocationCoordinate2D`.
struct GeoPoint: Codable, Hashable, Sendable {
    var latitude: Double
    var longitude: Double

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}
