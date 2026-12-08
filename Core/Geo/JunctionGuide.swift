import Foundation

/// Rule-based junction guidance. Phase 4 replaces `isOnSideBranch` with a learned model and uses this as the baseline.
enum JunctionGuide {
    /// How far before and after a junction the trail direction is measured.
    static let lookDistance = 25.0

    /// The turn the trail makes at `junction`.
    static func turn(at junction: Junction, on trail: Trail) -> TurnDirection {
        let before = trail.interpolated(at: max(0, junction.distance - lookDistance)).location
        let after = trail.interpolated(at: min(trail.totalDistance, junction.distance + lookDistance)).location
        let incoming = GeoMath.bearing(before, junction.location)
        let outgoing = GeoMath.bearing(junction.location, after)
        return TurnDirection(angle: GeoMath.angleDifference(from: incoming, to: outgoing))
    }

    /// True when `point` is clearly closer to one of the side paths than to the trail.
    static func isOnSideBranch(_ point: GeoPoint, at junction: Junction, offTrail: Double, margin: Double = 5) -> Bool {
        junction.branches.contains { branch in
            let offset = GeoMath.closestPoint(on: branch, cumulative: GeoMath.cumulativeDistances(branch), to: point).offset
            return offset < offTrail - margin
        }
    }
}
