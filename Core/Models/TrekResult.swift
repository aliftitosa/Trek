import Foundation

/// Summary of a finished leg: the climb to the summit or the walk back down.
struct TrekResult: Hashable, Sendable {
    let mountainID: String
    let mountainName: String
    let direction: TrekDirection
    let wasSimulated: Bool
    let duration: TimeInterval
    let distance: Double
    let elevationGain: Double
    let elevationLoss: Double
    let reachedAt: Date

    /// Average pace in seconds per kilometer, like Strava.
    var secondsPerKilometer: TimeInterval {
        distance > 0 ? duration / (distance / 1_000) : 0
    }

    /// Vertical meters per hour in the main direction of the leg.
    var verticalRate: Double {
        guard duration > 0 else { return 0 }
        let vertical = direction == .ascent ? elevationGain : elevationLoss
        return vertical / (duration / 3_600)
    }
}
