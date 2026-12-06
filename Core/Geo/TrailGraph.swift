import Foundation

/// Walkable path network built from OpenStreetMap ways, with shortest-path routing.
struct TrailGraph: Sendable {
    struct Edge: Sendable {
        let to: Int64
        let length: Double
    }

    private let locations: [Int64: GeoPoint]
    private let neighbors: [Int64: [Edge]]

    init(nodes: [OSMNode], ways: [OSMWay]) {
        var locations: [Int64: GeoPoint] = [:]
        for node in nodes {
            locations[node.id] = node.location
        }
        var neighbors: [Int64: [Edge]] = [:]
        for way in ways {
            for (a, b) in zip(way.nodeIDs, way.nodeIDs.dropFirst()) {
                guard let pointA = locations[a], let pointB = locations[b] else { continue }
                let length = GeoMath.distance(pointA, pointB)
                neighbors[a, default: []].append(Edge(to: b, length: length))
                neighbors[b, default: []].append(Edge(to: a, length: length))
            }
        }
        self.locations = locations
        self.neighbors = neighbors
    }

    var nodeCount: Int { neighbors.count }

    /// Nearest node that belongs to at least one path.
    func nearestNode(to point: GeoPoint) -> (id: Int64, distance: Double)? {
        var best: (id: Int64, distance: Double)?
        for id in neighbors.keys {
            guard let location = locations[id] else { continue }
            let distance = GeoMath.distance(location, point)
            if distance < (best?.distance ?? .infinity) {
                best = (id, distance)
            }
        }
        return best
    }

    /// Dijkstra shortest path. Returns nil when the two nodes are not connected.
    func shortestPath(from start: Int64, to goal: Int64) -> [GeoPoint]? {
        var cost: [Int64: Double] = [start: 0]
        var previous: [Int64: Int64] = [:]
        var queue = MinHeap()
        queue.push(start, priority: 0)

        while let item = queue.pop() {
            if item.id == goal { break }
            if item.priority > cost[item.id, default: .infinity] { continue }
            for edge in neighbors[item.id, default: []] {
                let next = item.priority + edge.length
                if next < cost[edge.to, default: .infinity] {
                    cost[edge.to] = next
                    previous[edge.to] = item.id
                    queue.push(edge.to, priority: next)
                }
            }
        }

        guard cost[goal] != nil else { return nil }
        var path = [goal]
        var current = goal
        while let step = previous[current] {
            path.append(step)
            current = step
        }
        return path.reversed().compactMap { locations[$0] }
    }
}
