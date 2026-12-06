import Foundation

/// A stretch of trail with one ground condition (nil = no recent report).
struct TrailSegment: Identifiable, Sendable {
    let id: Int
    let condition: GroundCondition?
    let points: [GeoPoint]
    let startDistance: Double
    let endDistance: Double
}
