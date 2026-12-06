import Foundation
import Observation
import SwiftData

/// Live navigation: snaps GPS to the trail, recalibrates pace, computes ETAs.
/// In simulation there is no GPS: the hiker is moved by hand with `simulate(to:)`.
/// For the descent the trail is reversed, so distances run from the summit to the basecamp.
@MainActor
@Observable
final class TrekMapViewModel {
    let data: MountainData
    let isSimulated: Bool
    let direction: TrekDirection
    private let provider: (any LocationProviding)?
    private let pace: PaceStore
    private let line: [GeoPoint]
    private let distances: [Double]

    private(set) var conditions: [GroundCondition?]
    private(set) var segments: [TrailSegment]
    private(set) var cumulative: [TimeInterval]
    private(set) var distanceAlong = 0.0
    private(set) var offTrail = 0.0
    private(set) var userPoint: GeoPoint?
    private(set) var altitude: Double
    private(set) var liveFactor: Double
    private(set) var result: TrekResult?
    private(set) var lastTime: Date?
    /// Set when the condition here comes from a hiker report instead of the weather estimate.
    private(set) var reportedHere: Date?

    @ObservationIgnored private var reports: [ReportSnapshot] = []
    @ObservationIgnored private var startTime: Date?
    @ObservationIgnored private var anchor: (time: Date, distance: Double)?
    @ObservationIgnored private let simulationStart = Date.now
    private let startFactor: Double

    /// `provider` is nil in simulation.
    init(data: MountainData, direction: TrekDirection = .ascent, provider: (any LocationProviding)?, pace: PaceStore) {
        let resolved = direction == .ascent ? data : MountainData(
            mountain: data.mountain,
            trailhead: data.trailhead,
            trail: data.trail.reversed(),
            contours: data.contours,
            forecast: data.forecast
        )
        self.data = resolved
        self.direction = direction
        self.provider = provider
        self.pace = pace
        isSimulated = provider == nil
        let trail = resolved.trail
        line = trail.points.map(\.location)
        distances = trail.points.map(\.distance)
        let estimated = ConditionResolver.conditions(for: trail, forecast: data.forecast, reports: [])
        conditions = estimated
        segments = ConditionResolver.segments(for: trail, conditions: estimated)
        cumulative = PaceModel.cumulativeTimes(trail: trail, conditions: estimated)
        altitude = trail.points.first?.elevation ?? 0
        liveFactor = pace.factor
        startFactor = pace.factor
        if isSimulated {
            simulate(to: 0)
        }
    }

    // MARK: Lifecycle

    func run() async {
        guard let provider else { return }
        for await sample in provider.updates() {
            handle(sample)
            if result != nil { break }
        }
    }

    /// Moves the simulated hiker to `distance` along the trail. Time advances as if walked at the starting pace.
    func simulate(to distance: Double) {
        guard isSimulated, result == nil else { return }
        let clamped = min(max(distance, 0), data.trail.totalDistance)
        let spot = data.trail.interpolated(at: clamped)
        let elapsed = modelTime(at: clamped) / startFactor
        handle(LocationSample(point: spot.location, altitude: spot.elevation, accuracy: 5, timestamp: simulationStart.addingTimeInterval(elapsed)))
    }

    func handle(_ sample: LocationSample) {
        let snap = GeoMath.closestPoint(on: line, cumulative: distances, to: sample.point)
        userPoint = sample.point
        offTrail = snap.offset
        if sample.accuracy <= 50, snap.offset <= 60 {
            distanceAlong = snap.distanceAlong
        }
        altitude = sample.altitude ?? data.trail.interpolated(at: distanceAlong).elevation
        if startTime == nil {
            startTime = sample.timestamp
            anchor = (sample.timestamp, distanceAlong)
        }
        calibrate(at: sample.timestamp)
        lastTime = sample.timestamp
        updateReportedHere()
        if result == nil, distanceAlong >= data.trail.totalDistance - 30 {
            finish(at: sample.timestamp)
        }
    }

    /// Compares real time with model time every 120 m of progress; rests are ignored.
    private func calibrate(at time: Date) {
        guard let anchor else { return }
        let moved = distanceAlong - anchor.distance
        if moved < -50 { self.anchor = (time, distanceAlong) }
        guard moved >= 120 else { return }
        let actual = time.timeIntervalSince(anchor.time)
        let model = modelTime(at: distanceAlong) - modelTime(at: anchor.distance)
        if actual > 0, model > 0, actual < model * 3 {
            let sample = model / actual
            liveFactor = min(max(liveFactor * 0.7 + sample * 0.3, 0.4), 1.6)
        }
        self.anchor = (time, distanceAlong)
    }

    private func finish(at time: Date) {
        // Only a real climb calibrates the personal pace; simulations and descents don't.
        if !isSimulated, direction == .ascent {
            pace.record(liveFactor)
        }
        result = TrekResult(
            mountainID: data.mountain.id,
            mountainName: data.mountain.name,
            direction: direction,
            wasSimulated: isSimulated,
            duration: time.timeIntervalSince(startTime ?? time),
            distance: data.trail.totalDistance,
            elevationGain: data.trail.ascent,
            elevationLoss: data.trail.descent,
            reachedAt: time
        )
    }

    // MARK: Conditions

    /// Ground comes from today's weather; a hiker report from the last 6 h overrides it.
    /// Reports are stored in basecamp → summit distances; flip them for the descent.
    func apply(reports: [ReportSnapshot]) {
        let total = data.trail.totalDistance
        self.reports = direction == .ascent ? reports : reports.map {
            ReportSnapshot(distance: total - $0.distance, condition: $0.condition, createdAt: $0.createdAt)
        }
        let reports = self.reports
        conditions = ConditionResolver.conditions(for: data.trail, forecast: data.forecast, reports: reports, now: .now)
        segments = ConditionResolver.segments(for: data.trail, conditions: conditions)
        cumulative = PaceModel.cumulativeTimes(trail: data.trail, conditions: conditions)
        updateReportedHere()
    }

    func report(_ condition: GroundCondition, in context: ModelContext) {
        let stored = direction == .ascent ? distanceAlong : data.trail.totalDistance - distanceAlong
        context.insert(ConditionReport(mountainID: data.mountain.id, distanceAlongTrail: stored, condition: condition, createdAt: .now))
        try? context.save()
    }

    private func updateReportedHere() {
        reportedHere = reports
            .filter { Date.now.timeIntervalSince($0.createdAt) <= 6 * 3_600 && abs($0.distance - distanceAlong) <= 200 }
            .map(\.createdAt)
            .max()
    }

    var currentCondition: GroundCondition? {
        conditions[safe: data.trail.nearestIndex(to: distanceAlong)] ?? nil
    }

    var groundReason: String {
        if let reportedHere {
            return "Reported by a hiker \(reportedHere.formatted(.relative(presentation: .named)))"
        }
        return GroundEstimator.estimate(forecast: data.forecast, at: .now, grade: currentGrade)?.reason ?? "No weather data"
    }

    // MARK: Derived values

    func modelTime(at distance: Double) -> TimeInterval {
        PaceModel.time(at: distance, trail: data.trail, cumulative: cumulative)
    }

    func eta(to distance: Double) -> TimeInterval {
        max(0, (modelTime(at: distance) - modelTime(at: distanceAlong)) / liveFactor)
    }

    var nextWaypoint: Waypoint? {
        data.trail.waypoints.first { $0.distance > distanceAlong + 15 }
    }

    /// "Summit" going up, "Basecamp" going down.
    var destinationTitle: String { direction == .ascent ? "Summit" : "Basecamp" }

    var destinationElevation: Double { data.trail.points.last?.elevation ?? data.mountain.summitElevation }

    /// Time to the end of this leg (summit or basecamp).
    var summitETA: TimeInterval { eta(to: data.trail.totalDistance) }

    /// ETAs are always counted from the real clock, also in simulation.
    var summitArrival: Date { Date.now.addingTimeInterval(summitETA) }

    var sunset: Date? { data.forecast?.nextSunset(after: .now) }

    var currentGrade: Double { data.trail.grade(at: distanceAlong) }

    /// Mountain temperature right now, corrected to the hiker's altitude.
    var temperatureNow: Double? {
        data.forecast?.temperature(at: .now, altitude: altitude)
    }

    var feelsLikeNow: Double? {
        data.forecast?.apparentTemperature(at: .now, altitude: altitude)
    }

    var weatherNow: HourlyWeather? {
        data.forecast?.hour(at: .now)
    }

    var sunrise: Date? { data.forecast?.nextSunrise(after: .now) }

    var isOffTrail: Bool { offTrail > 40 }
}
