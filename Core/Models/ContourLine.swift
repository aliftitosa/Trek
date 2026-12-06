import Foundation

/// One contour polyline at a given elevation.
struct ContourLine: Identifiable, Sendable {
    let id: Int
    let level: Double
    let points: [GeoPoint]

    /// Index contours are drawn thicker (every 125 m).
    var isIndex: Bool { Int(level.rounded()) % 125 == 0 }
}
