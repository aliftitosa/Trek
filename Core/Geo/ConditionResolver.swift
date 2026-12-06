import Foundation

/// Combines the weather-based estimate with hiker reports (a recent report wins).
enum ConditionResolver {
    static func conditions(
        for trail: Trail,
        forecast: WeatherForecast?,
        reports: [ReportSnapshot],
        now: Date = .now,
        radius: Double = 200,
        maxAge: TimeInterval = 6 * 3_600
    ) -> [GroundCondition?] {
        let estimated = GroundEstimator.conditions(for: trail, forecast: forecast, at: now)
        let recent = reports
            .filter { now.timeIntervalSince($0.createdAt) <= maxAge }
            .sorted { $0.createdAt > $1.createdAt }
        return trail.points.enumerated().map { index, point in
            recent.first { abs($0.distance - point.distance) <= radius }?.condition ?? estimated[index]
        }
    }

    /// The worst condition on the trail and how much of the trail it covers.
    static func headline(_ conditions: [GroundCondition?]) -> (condition: GroundCondition, share: Double)? {
        let known = conditions.compactMap { $0 }
        guard let worst = known.max(by: { $0.severity < $1.severity }) else { return nil }
        let share = Double(known.filter { $0 == worst }.count) / Double(known.count)
        return (worst, share)
    }

    /// Groups consecutive points with the same condition into drawable segments.
    static func segments(for trail: Trail, conditions: [GroundCondition?]) -> [TrailSegment] {
        let points = trail.points
        guard points.count > 1, conditions.count == points.count else { return [] }
        var result: [TrailSegment] = []
        var start = 0
        for index in 1..<points.count {
            let isLast = index == points.count - 1
            guard conditions[index] != conditions[start] || isLast else { continue }
            result.append(
                TrailSegment(
                    id: result.count,
                    condition: conditions[start],
                    points: points[start...index].map(\.location),
                    startDistance: points[start].distance,
                    endDistance: points[index].distance
                )
            )
            start = index
        }
        return result
    }
}
