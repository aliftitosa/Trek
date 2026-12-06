import MapKit
import SwiftUI
import Observation

/// Owns the map camera so our own controls (compass, 2D/3D, re-center) never fight the map.
/// Heading and pitch are tracked continuously; only the controls read them, so the map itself is not redrawn.
@MainActor
@Observable
final class TrekCameraModel {
    static let defaultDistance = 1_800.0
    static let tiltedPitch = 60.0

    var position: MapCameraPosition = .automatic
    private(set) var heading = 0.0
    private(set) var pitch = tiltedPitch
    @ObservationIgnored private var last: MapCamera?

    var is3D: Bool { pitch > 10 }

    /// Called by the map on every camera change.
    func update(_ camera: MapCamera) {
        last = camera
        if abs(camera.heading - heading) > 0.5 { heading = camera.heading }
        if abs(camera.pitch - pitch) > 0.5 { pitch = camera.pitch }
    }

    /// Moves to `coordinate`, keeping the user's zoom, heading and 2D/3D choice.
    func center(on coordinate: CLLocationCoordinate2D) {
        position = .camera(camera(at: coordinate))
    }

    /// Follows the GPS dot (live hikes).
    func followUser(fallback coordinate: CLLocationCoordinate2D) {
        position = .userLocation(followsHeading: false, fallback: .camera(camera(at: coordinate)))
    }

    func pointNorth() {
        guard let last else { return }
        position = .camera(MapCamera(centerCoordinate: last.centerCoordinate, distance: last.distance, heading: 0, pitch: last.pitch))
    }

    func togglePitch() {
        guard let last else { return }
        position = .camera(MapCamera(centerCoordinate: last.centerCoordinate, distance: last.distance, heading: last.heading, pitch: is3D ? 0 : Self.tiltedPitch))
    }

    private func camera(at coordinate: CLLocationCoordinate2D) -> MapCamera {
        MapCamera(
            centerCoordinate: coordinate,
            distance: last?.distance ?? Self.defaultDistance,
            heading: last?.heading ?? 0,
            pitch: last?.pitch ?? Self.tiltedPitch
        )
    }
}
