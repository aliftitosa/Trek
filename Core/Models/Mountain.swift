import Foundation

/// A mountain from the bundled catalog (`mountains.json`).
/// Only reference points live here; the trail itself is fetched from OpenStreetMap.
struct Mountain: Codable, Hashable, Identifiable, Sendable {
    let id: String
    let name: String
    let region: String
    let summit: GeoPoint
    let summitElevation: Double
    let trailheads: [Trailhead]
    let contacts: [EmergencyContact]
    let sources: [String]
}
