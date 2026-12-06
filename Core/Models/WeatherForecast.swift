import Foundation

/// Forecast (plus the last 2 days of observed-model weather) for a point at a given elevation.
struct WeatherForecast: Sendable {
    let elevation: Double
    let hourly: [HourlyWeather]
    let sunrises: [Date]
    let sunsets: [Date]

    func hour(at date: Date) -> HourlyWeather? {
        hourly.last { $0.time <= date } ?? hourly.first
    }

    func nextSunrise(after date: Date) -> Date? {
        sunrises.first { $0 > date }
    }

    func nextSunset(after date: Date) -> Date? {
        sunsets.first { $0 > date }
    }

    /// First hour at or after `date` (within `window`) with rain probability at or above `threshold` %.
    func firstRain(after date: Date, within window: TimeInterval, threshold: Int = 50) -> HourlyWeather? {
        let end = date.addingTimeInterval(window)
        return hourly.first { $0.time >= date && $0.time <= end && $0.precipitationProbability >= threshold }
    }

    /// Total rain (mm) in the `hours` before `date`.
    func rainfall(hours: Double, before date: Date) -> Double {
        let start = date.addingTimeInterval(-hours * 3_600)
        return hourly
            .filter { $0.time > start && $0.time <= date }
            .reduce(0) { $0 + $1.precipitation }
    }

    /// Temperature adjusted from the forecast elevation to `altitude` with the standard lapse rate (6.5 °C/km).
    func temperature(at date: Date, altitude: Double) -> Double? {
        guard let hour = hour(at: date) else { return nil }
        return hour.temperature + 6.5 * (elevation - altitude) / 1000
    }

    func apparentTemperature(at date: Date, altitude: Double) -> Double? {
        guard let hour = hour(at: date) else { return nil }
        return hour.apparentTemperature + 6.5 * (elevation - altitude) / 1000
    }
}
