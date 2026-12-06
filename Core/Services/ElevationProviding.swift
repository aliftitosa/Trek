import Foundation

protocol ElevationProviding: Sendable {
    /// Elevation in meters for each point, in the same order.
    func elevations(for points: [GeoPoint]) async throws -> [Double]
}
