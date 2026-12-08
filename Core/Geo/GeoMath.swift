import Foundation

/// Small geodesy helpers. Distances in meters.
enum GeoMath {
    static let earthRadius = 6_371_008.8

    /// Great-circle distance (haversine).
    static func distance(_ a: GeoPoint, _ b: GeoPoint) -> Double {
        let lat1 = a.latitude * .pi / 180
        let lat2 = b.latitude * .pi / 180
        let dLat = lat2 - lat1
        let dLon = (b.longitude - a.longitude) * .pi / 180
        let h = sin(dLat / 2) * sin(dLat / 2) + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * earthRadius * asin(min(1, h.squareRoot()))
    }

    /// Local flat projection around `origin`: x meters east, y meters north. Accurate over a few km.
    static func local(_ point: GeoPoint, origin: GeoPoint) -> SIMD2<Double> {
        let x = (point.longitude - origin.longitude) * .pi / 180 * earthRadius * cos(origin.latitude * .pi / 180)
        let y = (point.latitude - origin.latitude) * .pi / 180 * earthRadius
        return SIMD2(x, y)
    }

    static func lerp(_ a: GeoPoint, _ b: GeoPoint, _ t: Double) -> GeoPoint {
        GeoPoint(
            latitude: a.latitude + (b.latitude - a.latitude) * t,
            longitude: a.longitude + (b.longitude - a.longitude) * t
        )
    }

    /// Returns points every `spacing` meters along `line`, always keeping the first and last point.
    static func resample(_ line: [GeoPoint], spacing: Double) -> [GeoPoint] {
        guard line.count > 1, spacing > 0 else { return line }
        var result = [line[0]]
        var carried = 0.0
        for index in 1..<line.count {
            var start = line[index - 1]
            let end = line[index]
            var length = distance(start, end)
            guard length > 0 else { continue }
            while carried + length >= spacing {
                let t = (spacing - carried) / length
                let point = lerp(start, end, t)
                result.append(point)
                start = point
                length = distance(start, end)
                carried = 0
            }
            carried += length
        }
        if let last = line.last, result.last != last {
            result.append(last)
        }
        return result
    }

    /// Projects `point` onto the polyline. `cumulative[i]` is the distance along the line at `line[i]`.
    static func closestPoint(on line: [GeoPoint], cumulative: [Double], to point: GeoPoint) -> (distanceAlong: Double, offset: Double) {
        guard let first = line.first, line.count == cumulative.count else { return (0, .infinity) }
        guard line.count > 1 else { return (0, distance(first, point)) }
        var best = (distanceAlong: 0.0, offset: Double.infinity)
        for index in 0..<(line.count - 1) {
            let a = local(line[index], origin: point)
            let b = local(line[index + 1], origin: point)
            let ab = b - a
            let lengthSquared = (ab * ab).sum()
            let t = lengthSquared > 0 ? min(max((-a * ab).sum() / lengthSquared, 0), 1) : 0
            let projection = a + ab * t
            let offset = (projection * projection).sum().squareRoot()
            if offset < best.offset {
                let along = cumulative[index] + t * (cumulative[index + 1] - cumulative[index])
                best = (along, offset)
            }
        }
        return best
    }

    /// Compass bearing from `a` to `b`, degrees clockwise from north (0..<360).
    static func bearing(_ a: GeoPoint, _ b: GeoPoint) -> Double {
        let v = local(b, origin: a)
        let degrees = atan2(v.x, v.y) * 180 / .pi
        return (degrees + 360).truncatingRemainder(dividingBy: 360)
    }

    /// Signed turn from bearing `from` to bearing `to`, in -180...180 (positive = right).
    static func angleDifference(from: Double, to: Double) -> Double {
        var difference = (to - from).truncatingRemainder(dividingBy: 360)
        if difference > 180 { difference -= 360 }
        if difference < -180 { difference += 360 }
        return difference
    }

    /// Distance along `line` at each of its points.
    static func cumulativeDistances(_ line: [GeoPoint]) -> [Double] {
        var result: [Double] = []
        var total = 0.0
        for (index, point) in line.enumerated() {
            if index > 0 { total += distance(line[index - 1], point) }
            result.append(total)
        }
        return result
    }

    /// The point `meters` along `line`, clamped to its ends.
    static func point(along line: [GeoPoint], at meters: Double) -> GeoPoint? {
        guard var previous = line.first else { return nil }
        var walked = 0.0
        for next in line.dropFirst() {
            let length = distance(previous, next)
            if length > 0, walked + length >= meters {
                return lerp(previous, next, max(0, meters - walked) / length)
            }
            walked += length
            previous = next
        }
        return line.last
    }
}
