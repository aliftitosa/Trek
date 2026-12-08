import Foundation

extension Trail {
    /// Coordinates of the trail between two distances, with interpolated ends.
    func locations(from start: Double, to end: Double) -> [GeoPoint] {
        let lower = min(max(start, 0), totalDistance)
        let upper = min(max(end, 0), totalDistance)
        guard upper > lower else { return [] }
        var result = [interpolated(at: lower).location]
        result += points.filter { $0.distance > lower && $0.distance < upper }.map(\.location)
        result.append(interpolated(at: upper).location)
        return result
    }
}
