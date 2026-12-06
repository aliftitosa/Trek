import Foundation

protocol WeatherProviding: Sendable {
    /// Hourly forecast for `point`, corrected to `elevation` meters.
    func forecast(at point: GeoPoint, elevation: Double) async throws -> WeatherForecast
}
