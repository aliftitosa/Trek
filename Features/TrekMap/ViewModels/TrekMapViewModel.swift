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
    /// Where the hiker has actually walked, one point every ~8 m, to retrace the way back.
    private(set) var breadcrumbs: [GeoPoint] = []
    private(set) var wrongTurn: WrongTurnAlert?

    @ObservationIgnored private var reports: [ReportSnapshot] = []
    @ObservationIgnored private var startTime: Date?
    @ObservationIgnored private var anchor: (time: Date, distance: Double)?
    @ObservationIgnored private let simulationStart = Date.now
    @ObservationIgnored private var wrongTurnSamples = 0
    /// Last position that was on the trail, the target when the hiker wanders off.
    @ObservationIgnored private var lastOnTrail: GeoPoint?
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
        recordBreadcrumb(sample.point)
        if offTrail <= 15 { lastOnTrail = sample.point }
        evaluateWrongTurn(at: sample.point)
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

    /// Debug: walks the hiker into the side path of the next junction, to test the wrong-turn warning.
    func simulateWrongTurn() {
        guard isSimulated, result == nil,
              let junction = data.trail.junctions.first(where: { $0.distance >= distanceAlong - 20 }) ?? data.trail.junctions.last,
              let branch = junction.branches.first
        else { return }
        // Start at the junction, then two samples down the side path (the warning needs two in a row).
        simulate(to: junction.distance)
        let time = lastTime ?? .now
        for (step, meters) in [30.0, 45.0].enumerated() {
            guard let point = GeoMath.point(along: branch, at: meters) else { continue }
            handle(LocationSample(point: point, altitude: nil, accuracy: 5, timestamp: time.addingTimeInterval(Double(step + 1) * 20)))
        }
    }

    var canSimulateWrongTurn: Bool { isSimulated && !data.trail.junctions.isEmpty }

    // MARK: Junctions and the way back

    private func recordBreadcrumb(_ point: GeoPoint) {
        if let last = breadcrumbs.last, GeoMath.distance(last, point) < 8 { return }
        breadcrumbs.append(point)
        if breadcrumbs.count > 5_000 { breadcrumbs.removeFirst(breadcrumbs.count - 5_000) }
    }

    /// Two samples in a row on a side path near a junction raise the warning; back on the trail clears it.
    private func evaluateWrongTurn(at point: GeoPoint) {
        guard offTrail > 15 else {
            wrongTurnSamples = 0
            wrongTurn = nil
            return
        }
        guard let junction = data.trail.junctions.min(by: { GeoMath.distance($0.location, point) < GeoMath.distance($1.location, point) }),
              GeoMath.distance(junction.location, point) < 150,
              JunctionGuide.isOnSideBranch(point, at: junction, offTrail: offTrail)
        else {
            wrongTurnSamples = 0
            return
        }
        wrongTurnSamples += 1
        if wrongTurnSamples >= 2 {
            wrongTurn = WrongTurnAlert(junction: junction, distanceBack: GeoMath.distance(point, junction.location))
        }
    }

    /// The next fork within 200 m ahead (or just passed).
    var nextJunction: Junction? {
        data.trail.junctions.first { $0.distance > distanceAlong - 10 && $0.distance - distanceAlong < 200 }
    }

    func turn(at junction: Junction) -> TurnDirection {
        JunctionGuide.turn(at: junction, on: data.trail)
    }

    /// Changes from nil to an id when the hiker reaches a junction, to trigger a haptic.
    var arrivedJunctionID: Int? {
        guard let junction = nextJunction, abs(junction.distance - distanceAlong) < 15 else { return nil }
        return junction.id
    }

    /// Where to walk to get back on the trail, if the hiker is not on it.
    var wayBack: WayBack? {
        guard let here = userPoint else { return nil }
        if let wrongTurn {
            let distance = GeoMath.distance(here, wrongTurn.junction.location)
            return WayBack(
                title: "Wrong way",
                detail: "This is a side path. Walk back \(TrekFormat.meters(distance)) to the junction and \(turn(at: wrongTurn.junction).instruction.lowercased()).",
                target: wrongTurn.junction.location,
                distance: distance
            )
        }
        guard isOffTrail else { return nil }
        let target = lastOnTrail ?? data.trail.interpolated(at: distanceAlong).location
        let distance = GeoMath.distance(here, target)
        return WayBack(
            title: "Off the trail",
            detail: "Retrace your steps \(TrekFormat.meters(distance)) to where you left the trail.",
            target: target,
            distance: distance
        )
    }

    /// Compass bearing from the hiker to `target`.
    func bearing(to target: GeoPoint) -> Double? {
        userPoint.map { GeoMath.bearing($0, target) }
    }

    /// Direction the trail runs at the hiker's position (for the third-person camera).
    var travelBearing: Double {
        let total = data.trail.totalDistance
        let start = min(distanceAlong, max(total - 30, 0))
        let a = data.trail.interpolated(at: start).location
        let b = data.trail.interpolated(at: min(start + 30, total)).location
        return GeoMath.bearing(a, b)
    }

    /// Trail already walked, drawn dimmed.
    var passedLocations: [GeoPoint] {
        data.trail.locations(from: 0, to: distanceAlong)
    }

    /// The next 250 m, highlighted.
    var aheadLocations: [GeoPoint] {
        data.trail.locations(from: distanceAlong, to: distanceAlong + 250)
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
