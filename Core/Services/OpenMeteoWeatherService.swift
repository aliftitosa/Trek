import Foundation

/// Hourly forecast from Open-Meteo, including the last 2 days (for rain-based ground estimates).
/// The `elevation` parameter makes Open-Meteo correct temperature for the summit.
struct OpenMeteoWeatherService: WeatherProviding {
    let client: HTTPClient

    private struct Response: Decodable {
        let hourly: Hourly
        let daily: Daily

        struct Hourly: Decodable {
            let time: [Double]
            let temperature2m: [Double?]
            let apparentTemperature: [Double?]
            let precipitation: [Double?]
            let precipitationProbability: [Int?]
            let windSpeed10m: [Double?]
            let weatherCode: [Int?]

            // Explicit keys: `.convertFromSnakeCase` turns "temperature_2m" into "temperature2M"
            // (Foundation capitalizes the letter after a digit), so decoding failed silently.
            enum CodingKeys: String, CodingKey {
                case time
                case temperature2m = "temperature_2m"
                case apparentTemperature = "apparent_temperature"
                case precipitation
                case precipitationProbability = "precipitation_probability"
                case windSpeed10m = "wind_speed_10m"
                case weatherCode = "weather_code"
            }
        }

        struct Daily: Decodable {
            let sunrise: [Double]
            let sunset: [Double]
        }
    }

    func forecast(at point: GeoPoint, elevation: Double) async throws -> WeatherForecast {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: point.latitude.coordinateString),
            URLQueryItem(name: "longitude", value: point.longitude.coordinateString),
            URLQueryItem(name: "elevation", value: String(Int(elevation))),
            URLQueryItem(name: "hourly", value: "temperature_2m,apparent_temperature,precipitation,precipitation_probability,wind_speed_10m,weather_code"),
            URLQueryItem(name: "daily", value: "sunrise,sunset"),
            URLQueryItem(name: "timezone", value: "auto"),
            URLQueryItem(name: "timeformat", value: "unixtime"),
            URLQueryItem(name: "past_days", value: "2"),
            URLQueryItem(name: "forecast_days", value: "3")
        ]
        guard let url = components?.url else { throw URLError(.badURL) }
        // Weather changes: refresh after 1 hour; the stale copy is still used offline.
        let data = try await client.data(for: URLRequest(url: url), maxAge: 3_600)
        let response = try JSONDecoder().decode(Response.self, from: data)

        let hourly = response.hourly
        var hours: [HourlyWeather] = []
        for index in hourly.time.indices {
            guard let temperature = hourly.temperature2m[safe: index] ?? nil else { continue }
            hours.append(
                HourlyWeather(
                    time: Date(timeIntervalSince1970: hourly.time[index]),
                    temperature: temperature,
                    apparentTemperature: (hourly.apparentTemperature[safe: index] ?? nil) ?? temperature,
                    precipitation: (hourly.precipitation[safe: index] ?? nil) ?? 0,
                    precipitationProbability: (hourly.precipitationProbability[safe: index] ?? nil) ?? 0,
                    windSpeed: (hourly.windSpeed10m[safe: index] ?? nil) ?? 0,
                    weatherCode: (hourly.weatherCode[safe: index] ?? nil) ?? 0
                )
            )
        }
        return WeatherForecast(
            elevation: elevation,
            hourly: hours,
            sunrises: response.daily.sunrise.map(Date.init(timeIntervalSince1970:)),
            sunsets: response.daily.sunset.map(Date.init(timeIntervalSince1970:))
        )
    }
}
