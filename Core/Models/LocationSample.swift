import Foundation

/// One GPS fix (real or simulated).
struct LocationSample: Sendable {
    let point: GeoPoint
    /// Meters above sea level, nil when the device has no vertical fix.
    let altitude: Double?
    /// Horizontal accuracy in meters.
    let accuracy: Double
    let timestamp: Date
}
