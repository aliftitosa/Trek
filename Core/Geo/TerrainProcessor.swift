import Foundation

/// Runs CPU-heavy geo work (routing, contours) off the main actor.
actor TerrainProcessor {
    /// Max distance in meters between a reference point and the nearest OSM path node.
    private let maxSnapDistance = 400.0

    func route(in data: OSMData, from start: GeoPoint, to end: GeoPoint) throws -> [GeoPoint] {
        let graph = TrailGraph(nodes: data.nodes, ways: data.ways)
        guard let first = graph.nearestNode(to: start), let last = graph.nearestNode(to: end) else {
            throw TrekDataError.noTrailFound
        }
        guard first.distance <= maxSnapDistance else { throw TrekDataError.trailheadTooFar(first.distance) }
        guard last.distance <= maxSnapDistance else { throw TrekDataError.summitTooFar(last.distance) }
        guard let path = graph.shortestPath(from: first.id, to: last.id), path.count > 1 else {
            throw TrekDataError.noTrailFound
        }
        return path
    }

    func contours(grid: ElevationGrid, interval: Double) -> [ContourLine] {
        ContourBuilder.contours(grid: grid, interval: interval)
    }
}
