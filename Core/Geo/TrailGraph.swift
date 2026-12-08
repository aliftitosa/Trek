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
        shortestPathIDs(from: start, to: goal)?.compactMap { locations[$0] }
    }

    /// Node ids of the shortest path, start first.
    func shortestPathIDs(from start: Int64, to goal: Int64) -> [Int64]? {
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
        return path.reversed()
    }

    func location(of id: Int64) -> GeoPoint? {
        locations[id]
    }

    /// Distinct nodes connected to `id`.
    func neighborIDs(of id: Int64) -> [Int64] {
        var seen = Set<Int64>()
        return neighbors[id, default: []].map(\.to).filter { seen.insert($0).inserted }
    }

    /// Places on `path` where another walkable path leaves, each side path traced up to `branchLength` meters.
    /// Side paths shorter than `minBranchLength` (mapping stubs) are ignored.
    func junctions(along path: [Int64], branchLength: Double = 60, minBranchLength: Double = 15) -> [JunctionSite] {
        guard path.count > 2 else { return [] }
        var result: [JunctionSite] = []
        for index in 1..<(path.count - 1) {
            let id = path[index]
            guard let location = locations[id] else { continue }
            let onRoute: Set<Int64> = [path[index - 1], path[index + 1]]
            let branches = neighborIDs(of: id)
                .filter { !onRoute.contains($0) }
                .map { branch(from: id, through: $0, maxLength: branchLength) }
                .filter { (GeoMath.cumulativeDistances($0).last ?? 0) >= minBranchLength }
            if !branches.isEmpty {
                result.append(JunctionSite(location: location, branches: branches))
            }
        }
        return result
    }

    /// Walks from `junction` into `first` until `maxLength`, a dead end or the next junction.
    private func branch(from junction: Int64, through first: Int64, maxLength: Double) -> [GeoPoint] {
        guard let start = locations[junction], let next = locations[first] else { return [] }
        var points = [start, next]
        var length = GeoMath.distance(start, next)
        var previous = junction
        var current = first
        while length < maxLength {
            let onward = neighborIDs(of: current).filter { $0 != previous }
            guard onward.count == 1, let step = onward.first, let point = locations[step], let last = points.last else { break }
            length += GeoMath.distance(last, point)
            points.append(point)
            previous = current
            current = step
        }
        return points
    }
}
