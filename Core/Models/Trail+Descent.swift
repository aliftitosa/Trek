import Foundation

extension Trail {
    /// Total drop in meters (sum of negative elevation changes).
    var descent: Double {
        zip(points, points.dropFirst()).reduce(0) { total, pair in
            total + max(0, pair.0.elevation - pair.1.elevation)
        }
    }

    /// The same trail walked from the summit back to the basecamp.
    /// Distances are measured from the summit, so all pace and ETA logic works unchanged.
    func reversed() -> Trail {
        let total = totalDistance
        let flipped = points.reversed().enumerated().map { index, point in
            TrailPoint(index: index, location: point.location, elevation: point.elevation, distance: total - point.distance)
        }
        func flip(_ waypoints: [Waypoint]) -> [Waypoint] {
            waypoints.reversed().map {
                Waypoint(name: $0.name, distance: total - $0.distance, location: $0.location, elevation: $0.elevation)
            }
        }
        let junctions = self.junctions.reversed().map {
            Junction(distance: total - $0.distance, location: $0.location, branches: $0.branches)
        }
        return Trail(points: flipped, waypoints: flip(waypoints), waterSources: flip(waterSources), junctions: junctions)
    }
}
