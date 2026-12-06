import Foundation

/// Elevation from Open-Meteo (Copernicus DEM GLO-90). Max 100 coordinates per request.
struct OpenMeteoElevationService: ElevationProviding {
    let client: HTTPClient
    private static let batchSize = 100

    private struct Response: Decodable {
        let elevation: [Double]
    }

    func elevations(for points: [GeoPoint]) async throws -> [Double] {
        var result: [Double] = []
        result.reserveCapacity(points.count)
        var start = 0
        while start < points.count {
            let batch = Array(points[start..<min(start + Self.batchSize, points.count)])
            result += try await fetch(batch)
            start += Self.batchSize
        }
        guard result.count == points.count else { throw TrekDataError.incompleteElevation }
        return result
    }

    private func fetch(_ batch: [GeoPoint]) async throws -> [Double] {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/elevation")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: batch.map(\.latitude.coordinateString).joined(separator: ",")),
            URLQueryItem(name: "longitude", value: batch.map(\.longitude.coordinateString).joined(separator: ","))
        ]
        guard let url = components?.url else { throw URLError(.badURL) }
        // Terrain does not change: cache for 30 days.
        let data = try await client.data(for: URLRequest(url: url), maxAge: 30 * 86_400)
        let response = try JSONDecoder().decode(Response.self, from: data)
        guard response.elevation.count == batch.count else { throw TrekDataError.incompleteElevation }
        return response.elevation
    }
}
