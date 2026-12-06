import Foundation

/// Everything loaded for one mountain: route, terrain and weather.
struct MountainData: Sendable {
    let mountain: Mountain
    let trailhead: Trailhead
    let trail: Trail
    var contours: [ContourLine]
    var forecast: WeatherForecast?
}
