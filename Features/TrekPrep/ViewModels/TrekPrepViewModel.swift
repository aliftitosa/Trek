import Foundation
import Observation

@MainActor
@Observable
final class TrekPrepViewModel {
    struct Stop: Identifiable {
        let id: String
        let title: String
        let time: Date
        let systemImage: String
        let isWarning: Bool
    }

    struct BriefingItem: Identifiable {
        let id: String
        let title: String
        let value: String
        let detail: String
        let systemImage: String
    }

    let data: MountainData
    private let pace: PaceStore
    private let cumulative: [TimeInterval]
    private let conditions: [GroundCondition?]
    var departure: Date
    var simulate = false

    init(data: MountainData, pace: PaceStore) {
        self.data = data
        self.pace = pace
        let conditions = ConditionResolver.conditions(for: data.trail, forecast: data.forecast, reports: [])
        self.conditions = conditions
        cumulative = PaceModel.cumulativeTimes(trail: data.trail, conditions: conditions)
        departure = Self.nextHalfHour(after: .now)
    }

    var hikeDuration: TimeInterval {
        (cumulative.last ?? 0) / pace.factor
    }

    var summitArrival: Date {
        departure.addingTimeInterval(hikeDuration)
    }

    private var rainAfterSummit: HourlyWeather? {
        data.forecast?.firstRain(after: summitArrival, within: 12 * 3_600)
    }

    /// Start, summit, sunrise and "head down before rain", in time order.
    var stops: [Stop] {
        var result = [
            Stop(id: "start", title: "Start at \(data.trailhead.name)", time: departure, systemImage: "figure.hiking", isWarning: false),
            Stop(id: "summit", title: "Reach the summit", time: summitArrival, systemImage: "flag.fill", isWarning: false)
        ]
        if let sunrise = data.forecast?.nextSunrise(after: departure), sunrise.timeIntervalSince(departure) < 12 * 3_600 {
            result.append(Stop(id: "sunrise", title: "Sunrise", time: sunrise, systemImage: "sunrise", isWarning: false))
        }
        if let rain = rainAfterSummit {
            result.append(Stop(id: "rain", title: "Head down before rain", time: rain.time, systemImage: "cloud.rain", isWarning: true))
        }
        return result.sorted { $0.time < $1.time }
    }

    /// What a hiker needs to know before leaving: summit weather on arrival, ground, light, water, effort.
    var briefing: [BriefingItem] {
        var items: [BriefingItem] = []
        let forecast = data.forecast
        let summitElevation = data.trail.points.last?.elevation ?? data.mountain.summitElevation

        if let arrival = forecast?.hour(at: summitArrival),
           let temperature = forecast?.temperature(at: summitArrival, altitude: summitElevation),
           let feels = forecast?.apparentTemperature(at: summitArrival, altitude: summitElevation) {
            items.append(BriefingItem(id: "summit", title: "Summit on arrival", value: TrekFormat.temperature(temperature), detail: "Feels like \(TrekFormat.temperature(feels)) · \(arrival.summary)", systemImage: "thermometer.medium"))
            items.append(BriefingItem(id: "wind", title: "Wind at summit", value: "\(Int(arrival.windSpeed.rounded())) km/h", detail: arrival.windSpeed >= 30 ? "Strong: pack a windbreaker" : "Bring a warm layer", systemImage: "wind"))
        }

        if let estimate = GroundEstimator.estimate(forecast: forecast, at: departure, grade: GroundEstimator.steepGrade) {
            let headline = ConditionResolver.headline(conditions)?.condition ?? estimate.condition
            items.append(BriefingItem(id: "ground", title: "Trail ground", value: headline.label, detail: estimate.reason, systemImage: headline.symbolName))
        }

        if let sunrise = forecast?.nextSunrise(after: departure), departure < sunrise, sunrise.timeIntervalSince(departure) < 12 * 3_600 {
            items.append(BriefingItem(id: "light", title: "Light", value: "Headlamp", detail: "Dark until \(TrekFormat.time(sunrise))", systemImage: "flashlight.on.fill"))
        } else if let sunset = forecast?.nextSunset(after: departure) {
            items.append(BriefingItem(id: "light", title: "Light", value: "Until \(TrekFormat.time(sunset))", detail: "Be back before dark", systemImage: "sun.max"))
        }

        let liters = max(1, ((hikeDuration / 3_600) * 0.5 * 2).rounded(.up) / 2)
        let water = data.trail.waterSources
        items.append(BriefingItem(
            id: "water",
            title: "Water",
            value: "Carry \(liters.formatted(.number.precision(.fractionLength(0...1)))) L",
            detail: water.isEmpty ? "No water source mapped on the trail" : "\(water.count) source(s) mapped, first at \(TrekFormat.distance(water[0].distance))",
            systemImage: "drop.fill"
        ))

        items.append(BriefingItem(id: "effort", title: "Climb", value: TrekFormat.meters(data.trail.ascent), detail: "\(TrekFormat.distance(data.trail.totalDistance)) · \(TrekFormat.duration(hikeDuration)) up", systemImage: "arrow.up.forward"))
        return items
    }

    var planText: String {
        var lines = [
            "Hiking plan (Trek)",
            "\(data.mountain.name) via \(data.trailhead.name)",
            "Start \(TrekFormat.time(departure)), summit around \(TrekFormat.time(summitArrival))"
        ]
        if let rain = rainAfterSummit {
            lines.append("Heading down before \(TrekFormat.time(rain.time)) (rain \(rain.precipitationProbability)%)")
        }
        lines.append("Emergency: Basarnas 115")
        return lines.joined(separator: "\n")
    }

    static func nextHalfHour(after date: Date) -> Date {
        let calendar = Calendar.current
        let minute = calendar.component(.minute, from: date)
        let add = minute < 30 ? 30 - minute : 60 - minute
        let rounded = calendar.date(byAdding: .minute, value: add, to: date) ?? date
        return calendar.date(bySetting: .second, value: 0, of: rounded) ?? rounded
    }
}
