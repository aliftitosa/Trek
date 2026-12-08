import Foundation

/// A route from a trailhead to the summit, resampled every ~25 m with real elevations.
struct Trail: Hashable, Sendable {
    let points: [TrailPoint]
    let waypoints: [Waypoint]
    /// Water sources within 150 m of the trail (from OpenStreetMap).
    var waterSources: [Waypoint] = []
    /// Places where a side path leaves the trail, in trail order.
    var junctions: [Junction] = []

    var totalDistance: Double { points.last?.distance ?? 0 }

    /// Total climb in meters (sum of positive elevation changes).
    var ascent: Double {
        zip(points, points.dropFirst()).reduce(0) { total, pair in
            total + max(0, pair.1.elevation - pair.0.elevation)
        }
    }

    var elevationRange: ClosedRange<Double> {
        let elevations = points.map(\.elevation)
        let low = elevations.min() ?? 0
        return low...max(low, elevations.max() ?? low)
    }

    var center: GeoPoint {
        guard !points.isEmpty else { return GeoPoint(latitude: 0, longitude: 0) }
        let count = Double(points.count)
        return GeoPoint(
            latitude: points.map(\.location.latitude).reduce(0, +) / count,
            longitude: points.map(\.location.longitude).reduce(0, +) / count
        )
    }

    /// Index `i` of the segment `points[i]...points[i + 1]` that contains `distance`.
    func segmentIndex(at distance: Double) -> Int {
        guard points.count > 1 else { return 0 }
        let index = points.lastIndex { $0.distance <= distance } ?? 0
        return min(index, points.count - 2)
    }

    func nearestIndex(to distance: Double) -> Int {
        guard points.count > 1 else { return 0 }
        let index = segmentIndex(at: distance)
        let next = index + 1
        return abs(points[next].distance - distance) < abs(points[index].distance - distance) ? next : index
    }

    func interpolated(at distance: Double) -> (location: GeoPoint, elevation: Double) {
        guard let first = points.first else { return (GeoPoint(latitude: 0, longitude: 0), 0) }
        guard points.count > 1 else { return (first.location, first.elevation) }
        let index = segmentIndex(at: distance)
        let a = points[index]
        let b = points[index + 1]
        let span = b.distance - a.distance
        let t = span > 0 ? min(max((distance - a.distance) / span, 0), 1) : 0
        let location = GeoPoint(
            latitude: a.location.latitude + (b.location.latitude - a.location.latitude) * t,
            longitude: a.location.longitude + (b.location.longitude - a.location.longitude) * t
        )
        return (location, a.elevation + (b.elevation - a.elevation) * t)
    }

    /// Slope (rise over run) of the segment at `distance`.
    func grade(at distance: Double) -> Double {
        guard points.count > 1 else { return 0 }
        let index = segmentIndex(at: distance)
        let a = points[index]
        let b = points[index + 1]
        let run = b.distance - a.distance
        return run > 0 ? (b.elevation - a.elevation) / run : 0
    }
}
