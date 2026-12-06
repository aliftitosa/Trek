import CoreLocation

/// Real GPS through `CLLocationUpdate.liveUpdates`, tuned for walking.
struct LiveLocationProvider: LocationProviding {
    func updates() -> AsyncStream<LocationSample> {
        AsyncStream { continuation in
            let task = Task {
                // Keeps "When In Use" authorization alive while we stream.
                let session = CLServiceSession(authorization: .whenInUse)
                do {
                    for try await update in CLLocationUpdate.liveUpdates(.fitness) {
                        guard let location = update.location else { continue }
                        continuation.yield(
                            LocationSample(
                                point: GeoPoint(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude),
                                altitude: location.verticalAccuracy >= 0 ? location.altitude : nil,
                                accuracy: location.horizontalAccuracy,
                                timestamp: location.timestamp
                            )
                        )
                    }
                } catch {
                    // Stream ended (cancelled or denied); finish below.
                }
                withExtendedLifetime(session) {}
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
