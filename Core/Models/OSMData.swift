import Foundation

struct OSMNode: Sendable {
    let id: Int64
    let location: GeoPoint
}

struct OSMWay: Sendable {
    let id: Int64
    let nodeIDs: [Int64]
}

struct NamedPlace: Sendable {
    let name: String
    let location: GeoPoint
}

/// Paths, named places and water sources returned by the Overpass API.
struct OSMData: Sendable {
    let nodes: [OSMNode]
    let ways: [OSMWay]
    let places: [NamedPlace]
    /// Springs and drinking-water points mapped in OpenStreetMap.
    let waterSources: [GeoPoint]
}
