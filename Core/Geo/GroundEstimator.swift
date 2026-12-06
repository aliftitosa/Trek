import Foundation

/// Ground condition estimated from recent rain, so hikers get a status without waiting for reports.
struct GroundEstimate: Equatable, Sendable {
    let condition: GroundCondition
    let reason: String
}

enum GroundEstimator {
    /// Grade (rise over run) above which wet ground counts as slippery.
    static let steepGrade = 0.2

    /// Condition for a stretch with slope `grade`, from rain in the last 3 and 24 hours.
    static func estimate(rainLast3h: Double, rainLast24h: Double, grade: Double) -> GroundEstimate {
        let steep = abs(grade) >= steepGrade
        if rainLast3h >= 1 {
            return GroundEstimate(condition: steep ? .slippery : .muddy, reason: "Raining now · \(format(rainLast3h)) mm in 3 h")
        }
        if rainLast24h >= 8 {
            return GroundEstimate(condition: steep ? .slippery : .muddy, reason: "\(format(rainLast24h)) mm of rain in 24 h")
        }
        if rainLast24h >= 2 {
            return GroundEstimate(condition: steep ? .slippery : .wet, reason: "\(format(rainLast24h)) mm of rain in 24 h")
        }
        return GroundEstimate(condition: .dry, reason: "No significant rain in 24 h")
    }

    static func estimate(forecast: WeatherForecast?, at date: Date, grade: Double) -> GroundEstimate? {
        guard let forecast else { return nil }
        return estimate(
            rainLast3h: forecast.rainfall(hours: 3, before: date),
            rainLast24h: forecast.rainfall(hours: 24, before: date),
            grade: grade
        )
    }

    /// One estimated condition per trail point.
    static func conditions(for trail: Trail, forecast: WeatherForecast?, at date: Date) -> [GroundCondition?] {
        guard let forecast else { return Array(repeating: nil, count: trail.points.count) }
        let rain3 = forecast.rainfall(hours: 3, before: date)
        let rain24 = forecast.rainfall(hours: 24, before: date)
        return trail.points.map { point in
            estimate(rainLast3h: rain3, rainLast24h: rain24, grade: trail.grade(at: point.distance)).condition
        }
    }

    private static func format(_ millimeters: Double) -> String {
        millimeters.formatted(.number.precision(.fractionLength(0...1)))
    }
}
