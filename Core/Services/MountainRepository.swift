import Foundation

/// Combines OSM paths, Open-Meteo elevation and weather into `MountainData`.
struct MountainRepository: Sendable {
    let elevation: any ElevationProviding
    let weather: any WeatherProviding
    let trails: any TrailProviding
    let processor: TerrainProcessor

    static func live() -> MountainRepository {
        let client = HTTPClient(cache: ResponseCache())
        return MountainRepository(
            elevation: OpenMeteoElevationService(client: client),
            weather: OpenMeteoWeatherService(client: client),
            trails: OverpassTrailService(client: client),
            processor: TerrainProcessor()
        )
    }

    /// Routes along real OSM paths from the trailhead to the summit and adds real elevations.
    func loadTrail(for mountain: Mountain, from trailhead: Trailhead) async throws -> Trail {
        let start = trailhead.location
        let end = mountain.summit
        let center = GeoMath.lerp(start, end, 0.5)
        let radius = GeoMath.distance(start, end) / 2 + 1_200

        let osm = try await trails.osmData(around: center, radius: radius)
        let route = try await processor.route(in: osm, from: start, to: end)
        let sampled = GeoMath.resample(route.path, spacing: 25)
        let elevations = try await elevation.elevations(for: sampled)

        var points: [TrailPoint] = []
        var distance = 0.0
        for (index, location) in sampled.enumerated() {
            if index > 0 { distance += GeoMath.distance(sampled[index - 1], location) }
            points.append(TrailPoint(index: index, location: location, elevation: elevations[index], distance: distance))
        }
        let waypoints = Self.waypoints(from: osm.places, along: points, trailheadName: trailhead.name)
        let water = Self.waterSources(osm.waterSources, along: points)
        let junctions = Self.junctions(route.junctions, along: points)
        return Trail(points: points, waypoints: waypoints, waterSources: water, junctions: junctions)
    }

    /// Places junction sites on the resampled trail and merges sites closer than 15 m (one real fork).
    static func junctions(_ sites: [JunctionSite], along points: [TrailPoint]) -> [Junction] {
        let line = points.map(\.location)
        let cumulative = points.map(\.distance)
        let placed = sites
            .map { site in (site, GeoMath.closestPoint(on: line, cumulative: cumulative, to: site.location).distanceAlong) }
            .sorted { $0.1 < $1.1 }
        var result: [Junction] = []
        for (site, distance) in placed {
            if let last = result.last, distance - last.distance < 15 {
                result[result.count - 1] = Junction(distance: last.distance, location: last.location, branches: last.branches + site.branches)
            } else {
                result.append(Junction(distance: distance, location: site.location, branches: site.branches))
            }
        }
        return result
    }

    /// Elevation grid around the trail (~90 m spacing) turned into 25 m contours.
    func loadContours(for trail: Trail, interval: Double = 25, size: Int = 30) async throws -> [ContourLine] {
        let lats = trail.points.map(\.location.latitude)
        let lons = trail.points.map(\.location.longitude)
        guard let minLat = lats.min(), let maxLat = lats.max(), let minLon = lons.min(), let maxLon = lons.max() else { return [] }
        let margin = 600.0
        let latMargin = margin / 111_320
        let lonMargin = margin / (111_320 * cos(minLat * .pi / 180))
        let south = minLat - latMargin
        let west = minLon - lonMargin
        let latStep = (maxLat + latMargin - south) / Double(size - 1)
        let lonStep = (maxLon + lonMargin - west) / Double(size - 1)

        var locations: [GeoPoint] = []
        for row in 0..<size {
            for col in 0..<size {
                locations.append(GeoPoint(latitude: south + Double(row) * latStep, longitude: west + Double(col) * lonStep))
            }
        }
        let values = try await elevation.elevations(for: locations)
        let grid = ElevationGrid(south: south, west: west, latStep: latStep, lonStep: lonStep, rows: size, cols: size, values: values)
        return await processor.contours(grid: grid, interval: interval)
    }

    func loadForecast(for mountain: Mountain) async throws -> WeatherForecast {
        try await weather.forecast(at: mountain.summit, elevation: mountain.summitElevation)
    }

    /// Springs and drinking water within 150 m of the trail, ordered along it.
    static func waterSources(_ sources: [GeoPoint], along points: [TrailPoint]) -> [Waypoint] {
        let line = points.map(\.location)
        let cumulative = points.map(\.distance)
        return sources.compactMap { source in
            let snap = GeoMath.closestPoint(on: line, cumulative: cumulative, to: source)
            guard snap.offset <= 150 else { return nil }
            let nearest = points.min { abs($0.distance - snap.distanceAlong) < abs($1.distance - snap.distanceAlong) }
            return Waypoint(name: "Water", distance: snap.distanceAlong, location: source, elevation: nearest?.elevation ?? 0)
        }
        .sorted { $0.distance < $1.distance }
    }

    /// Basecamp, named OSM places within 80 m of the trail, and the summit.
    static func waypoints(from places: [NamedPlace], along points: [TrailPoint], trailheadName: String) -> [Waypoint] {
        guard let first = points.first, let last = points.last else { return [] }
        let line = points.map(\.location)
        let cumulative = points.map(\.distance)
        var result = [Waypoint(name: "Basecamp \(trailheadName)", distance: 0, location: first.location, elevation: first.elevation)]
        for place in places {
            let snap = GeoMath.closestPoint(on: line, cumulative: cumulative, to: place.location)
            guard snap.offset <= 80, snap.distanceAlong > 50, snap.distanceAlong < last.distance - 50 else { continue }
            let nearest = points.min { abs($0.distance - snap.distanceAlong) < abs($1.distance - snap.distanceAlong) } ?? first
            result.append(Waypoint(name: place.name, distance: snap.distanceAlong, location: nearest.location, elevation: nearest.elevation))
        }
        result.append(Waypoint(name: "Summit", distance: last.distance, location: last.location, elevation: last.elevation))

        var seen = Set<String>()
        return result
            .sorted { $0.distance < $1.distance }
            .filter { seen.insert($0.name.lowercased()).inserted }
    }
}
