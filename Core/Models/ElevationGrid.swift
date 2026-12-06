import Foundation

/// A regular grid of elevations. Row 0 is the southern edge, column 0 the western edge.
struct ElevationGrid: Sendable {
    let south: Double
    let west: Double
    let latStep: Double
    let lonStep: Double
    let rows: Int
    let cols: Int
    /// Row-major values, `rows * cols` long.
    let values: [Double]

    func value(row: Int, col: Int) -> Double {
        values[row * cols + col]
    }

    /// Converts fractional grid coordinates to a geographic point.
    func location(row: Double, col: Double) -> GeoPoint {
        GeoPoint(latitude: south + row * latStep, longitude: west + col * lonStep)
    }
}
