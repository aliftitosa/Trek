import Foundation

/// One resampled point on a trail, with its real elevation (meters) and
/// horizontal distance from the trailhead (meters).
struct TrailPoint: Hashable, Identifiable, Sendable {
    let index: Int
    let location: GeoPoint
    let elevation: Double
    let distance: Double

    var id: Int { index }
}
