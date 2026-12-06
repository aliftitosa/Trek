import Foundation
import Observation

@MainActor
@Observable
final class MountainDetailViewModel {
    let mountain: Mountain
    private let store: MountainDataStore
    private let pace: PaceStore
    private(set) var reports: [ReportSnapshot] = []

    init(mountain: Mountain, store: MountainDataStore, pace: PaceStore) {
        self.mountain = mountain
        self.store = store
        self.pace = pace
    }

    var phase: LoadPhase { store.phase(for: mountain.id) }
    var data: MountainData? { store.data[mountain.id] }

    func load() async {
        await store.load(mountain)
    }

    func retry() async {
        await store.load(mountain, force: true)
    }

    func apply(reports: [ReportSnapshot]) {
        self.reports = reports
    }

    // MARK: Trail

    var conditions: [GroundCondition?] {
        guard let data else { return [] }
        return ConditionResolver.conditions(for: data.trail, forecast: data.forecast, reports: reports)
    }

    /// Basecamp to summit, adjusted by the hiker's personal pace.
    var estimatedDuration: TimeInterval? {
        guard let trail = data?.trail else { return nil }
        let times = PaceModel.cumulativeTimes(trail: trail, conditions: conditions)
        return (times.last ?? 0) / pace.factor
    }

    var durationCaption: String {
        pace.isCalibrated ? "your pace" : "standard pace"
    }

    /// Worst condition on the trail, phrased for the card.
    var groundHeadline: (condition: GroundCondition, title: String)? {
        guard let headline = ConditionResolver.headline(conditions) else { return nil }
        let title: String
        if headline.condition == .dry {
            title = "Dry trail"
        } else if headline.share > 0.6 {
            title = "\(headline.condition.label) most of the way"
        } else {
            title = "\(headline.condition.label) on steep sections"
        }
        return (headline.condition, title)
    }

    var groundReason: String? {
        GroundEstimator.estimate(forecast: data?.forecast, at: .now, grade: 0)?.reason
    }

    // MARK: Weather at the summit, right now

    var summitNow: HourlyWeather? { data?.forecast?.hour(at: .now) }

    var basecampTemperature: Double? {
        guard let data, let start = data.trail.points.first else { return nil }
        return data.forecast?.temperature(at: .now, altitude: start.elevation)
    }

    var rainOutlook: String {
        guard let rain = data?.forecast?.firstRain(after: .now, within: 12 * 3_600) else {
            return "No rain expected in the next 12 h"
        }
        return "Rain likely from \(TrekFormat.time(rain.time)) (\(rain.precipitationProbability)%)"
    }

    var sunrise: Date? { data?.forecast?.nextSunrise(after: .now) }
    var sunset: Date? { data?.forecast?.nextSunset(after: .now) }
}
