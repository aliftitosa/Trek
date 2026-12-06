import Foundation

/// Builds contour polylines from an elevation grid with marching squares.
enum ContourBuilder {
    private struct GridPoint: Hashable {
        let x: Double
        let y: Double
    }

    static func contours(grid: ElevationGrid, interval: Double) -> [ContourLine] {
        guard grid.rows > 1, grid.cols > 1, interval > 0,
              let lowest = grid.values.min(), let highest = grid.values.max() else { return [] }
        var lines: [ContourLine] = []
        var level = (lowest / interval).rounded(.up) * interval
        while level <= highest {
            for chain in join(segments(level: level, grid: grid)) where chain.count >= 3 {
                let points = chain.map { grid.location(row: $0.y, col: $0.x) }
                lines.append(ContourLine(id: lines.count, level: level, points: points))
            }
            level += interval
        }
        return lines
    }

    private static func segments(level: Double, grid: ElevationGrid) -> [(GridPoint, GridPoint)] {
        var result: [(GridPoint, GridPoint)] = []

        func crossing(_ valueA: Double, _ valueB: Double, _ pointA: GridPoint, _ pointB: GridPoint) -> GridPoint? {
            guard (valueA < level) != (valueB < level) else { return nil }
            let t = (level - valueA) / (valueB - valueA)
            return GridPoint(x: pointA.x + (pointB.x - pointA.x) * t, y: pointA.y + (pointB.y - pointA.y) * t)
        }

        for row in 0..<(grid.rows - 1) {
            for col in 0..<(grid.cols - 1) {
                // Corners: 0 bottom-left, 1 bottom-right, 2 top-right, 3 top-left.
                let v0 = grid.value(row: row, col: col)
                let v1 = grid.value(row: row, col: col + 1)
                let v2 = grid.value(row: row + 1, col: col + 1)
                let v3 = grid.value(row: row + 1, col: col)
                let p0 = GridPoint(x: Double(col), y: Double(row))
                let p1 = GridPoint(x: Double(col + 1), y: Double(row))
                let p2 = GridPoint(x: Double(col + 1), y: Double(row + 1))
                let p3 = GridPoint(x: Double(col), y: Double(row + 1))

                // Edge order and direction match the neighbouring cells, so shared points are identical.
                let bottom = crossing(v0, v1, p0, p1)
                let right = crossing(v1, v2, p1, p2)
                let top = crossing(v3, v2, p3, p2)
                let left = crossing(v0, v3, p0, p3)
                let hits = [bottom, right, top, left].compactMap { $0 }

                if hits.count == 2 {
                    result.append((hits[0], hits[1]))
                } else if hits.count == 4, let bottom, let right, let top, let left {
                    let center = (v0 + v1 + v2 + v3) / 4
                    if (center < level) == (v0 < level) {
                        result.append((bottom, right))
                        result.append((top, left))
                    } else {
                        result.append((bottom, left))
                        result.append((right, top))
                    }
                }
            }
        }
        return result
    }

    /// Joins loose segments into polylines by matching endpoints.
    private static func join(_ segments: [(GridPoint, GridPoint)]) -> [[GridPoint]] {
        var byEndpoint: [GridPoint: [Int]] = [:]
        for (index, segment) in segments.enumerated() {
            byEndpoint[segment.0, default: []].append(index)
            byEndpoint[segment.1, default: []].append(index)
        }
        var used = Array(repeating: false, count: segments.count)
        var chains: [[GridPoint]] = []

        func nextUnused(at point: GridPoint) -> Int? {
            byEndpoint[point]?.first { !used[$0] }
        }

        for index in segments.indices where !used[index] {
            used[index] = true
            var chain = [segments[index].0, segments[index].1]
            while let tail = chain.last, let next = nextUnused(at: tail) {
                used[next] = true
                let segment = segments[next]
                chain.append(segment.0 == tail ? segment.1 : segment.0)
            }
            while let head = chain.first, let next = nextUnused(at: head) {
                used[next] = true
                let segment = segments[next]
                chain.insert(segment.0 == head ? segment.1 : segment.0, at: 0)
            }
            chains.append(chain)
        }
        return chains
    }
}
