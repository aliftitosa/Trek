import Foundation

/// Time estimates: Tobler's hiking function per segment, slowed by ground condition.
/// The personal pace factor is applied by the caller (time / factor).
enum PaceModel {
    /// Walking speed in km/h for a slope (rise over run). Peaks at 6 km/h on a 5% descent.
    static func toblerSpeed(grade: Double) -> Double {
        6 * exp(-3.5 * abs(grade + 0.05))
    }

    /// Cumulative seconds from the trailhead to each trail point, at personal factor 1.0.
    static func cumulativeTimes(trail: Trail, conditions: [GroundCondition?]) -> [TimeInterval] {
        let points = trail.points
        guard points.count > 1 else { return Array(repeating: 0, count: points.count) }
        var times: [TimeInterval] = [0]
        for index in 1..<points.count {
            let a = points[index - 1]
            let b = points[index]
            let run = b.distance - a.distance
            let grade = run > 0 ? (b.elevation - a.elevation) / run : 0
            let factor = index < conditions.count ? (conditions[index]?.paceFactor ?? 1) : 1
            let metersPerSecond = max(toblerSpeed(grade: grade) * factor / 3.6, 0.05)
            times.append((times.last ?? 0) + run / metersPerSecond)
        }
        return times
    }

    /// Model time (seconds, factor 1.0) at `distance`, interpolated between points.
    static func time(at distance: Double, trail: Trail, cumulative: [TimeInterval]) -> TimeInterval {
        guard trail.points.count > 1, cumulative.count == trail.points.count else { return 0 }
        let index = trail.segmentIndex(at: distance)
        let a = trail.points[index]
        let b = trail.points[index + 1]
        let span = b.distance - a.distance
        let t = span > 0 ? min(max((distance - a.distance) / span, 0), 1) : 0
        return cumulative[index] + (cumulative[index + 1] - cumulative[index]) * t
    }
}
