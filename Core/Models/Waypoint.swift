import Foundation

/// A named place on the trail (basecamp, pos, camp, summit).
struct Waypoint: Hashable, Identifiable, Sendable {
    let name: String
    let distance: Double
    let location: GeoPoint
    let elevation: Double

    var id: String { "\(name)-\(Int(distance))" }
}
