import Foundation

protocol TrailProviding: Sendable {
    /// Walkable paths and named places within `radius` meters of `center`.
    func osmData(around center: GeoPoint, radius: Double) async throws -> OSMData
}
