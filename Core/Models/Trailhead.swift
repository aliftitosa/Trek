import Foundation

/// A starting point (basecamp) for a route to the summit.
struct Trailhead: Codable, Hashable, Identifiable, Sendable {
    let id: String
    let name: String
    let location: GeoPoint
    let note: String?
}
