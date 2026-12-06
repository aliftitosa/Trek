import Foundation

/// One hour of forecast from Open-Meteo, corrected to the requested elevation.
struct HourlyWeather: Hashable, Sendable {
    let time: Date
    let temperature: Double
    let apparentTemperature: Double
    /// Rain/snow in the hour, millimeters.
    let precipitation: Double
    let precipitationProbability: Int
    let windSpeed: Double
    let weatherCode: Int

    /// SF Symbol for the WMO weather code.
    var symbolName: String {
        switch weatherCode {
        case 0: "sun.max"
        case 1...3: "cloud.sun"
        case 45, 48: "cloud.fog"
        case 51...57: "cloud.drizzle"
        case 61...67: "cloud.rain"
        case 71...77: "cloud.snow"
        case 80...82: "cloud.heavyrain"
        case 95...99: "cloud.bolt.rain"
        default: "cloud"
        }
    }

    /// Short English description of the WMO weather code.
    var summary: String {
        switch weatherCode {
        case 0: "Clear"
        case 1: "Mostly clear"
        case 2: "Partly cloudy"
        case 3: "Overcast"
        case 45, 48: "Fog"
        case 51...57: "Drizzle"
        case 61...67: "Rain"
        case 71...77: "Snow"
        case 80...82: "Rain showers"
        case 95...99: "Thunderstorm"
        default: "Cloudy"
        }
    }
}
