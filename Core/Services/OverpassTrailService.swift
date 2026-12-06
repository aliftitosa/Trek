import Foundation

/// Hiking paths, named stops and water sources from OpenStreetMap via the public Overpass API.
/// Data © OpenStreetMap contributors, ODbL. The attribution is shown in the UI.
struct OverpassTrailService: TrailProviding {
    let client: HTTPClient
    private static let endpoint = URL(string: "https://overpass-api.de/api/interpreter")

    private struct Response: Decodable {
        let elements: [Element]

        struct Element: Decodable {
            let type: String
            let id: Int64
            let lat: Double?
            let lon: Double?
            let nodes: [Int64]?
            let tags: [String: String]?
        }
    }

    func osmData(around center: GeoPoint, radius: Double) async throws -> OSMData {
        guard let endpoint = Self.endpoint else { throw URLError(.badURL) }
        let around = "(around:\(Int(radius)),\(center.latitude.coordinateString),\(center.longitude.coordinateString))"
        let query = """
        [out:json][timeout:25];
        way["highway"~"^(path|footway|track|steps|bridleway)$"]\(around)->.trails;
        .trails out body;
        .trails >;
        out skel qt;
        node["name"~"pos|puncak|camp|shelter|sabana|basecamp",i]\(around);
        out body;
        node["natural"="spring"]\(around);
        out body;
        node["amenity"~"^(drinking_water|water_point)$"]\(around);
        out body;
        """
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))
        let encoded = query.addingPercentEncoding(withAllowedCharacters: allowed) ?? ""

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.httpBody = Data("data=\(encoded)".utf8)
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue("Trek-iOS/0.2 (hiking prototype)", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 40

        // Paths rarely change: cache for 7 days.
        let data = try await client.data(for: request, maxAge: 7 * 86_400)
        let response = try JSONDecoder().decode(Response.self, from: data)

        var nodes: [OSMNode] = []
        var ways: [OSMWay] = []
        var places: [NamedPlace] = []
        var water: [GeoPoint] = []
        for element in response.elements {
            switch element.type {
            case "node":
                guard let lat = element.lat, let lon = element.lon else { continue }
                let location = GeoPoint(latitude: lat, longitude: lon)
                nodes.append(OSMNode(id: element.id, location: location))
                let tags = element.tags ?? [:]
                if tags["natural"] == "spring" || tags["amenity"] == "drinking_water" || tags["amenity"] == "water_point" {
                    water.append(location)
                } else if let name = tags["name"] {
                    places.append(NamedPlace(name: name, location: location))
                }
            case "way":
                ways.append(OSMWay(id: element.id, nodeIDs: element.nodes ?? []))
            default:
                continue
            }
        }
        return OSMData(nodes: nodes, ways: ways, places: places, waterSources: water)
    }
}
