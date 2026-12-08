import CoreLocation
import MapboxMaps
import Observation
import SwiftUI

/// Owns the map viewport. By default it is a third-person camera: behind the hiker, tilted,
/// with the direction of travel pointing up. Moving the map by hand pauses that until re-center.
@MainActor
@Observable
final class TrekCameraModel {
    static let defaultZoom = 16.5
    /// Following the hiker never zooms out further than this, so a wide view can't hide the hiker.
    static let minimumFollowZoom = 13.0
    static let tiltedPitch = 60.0

    var viewport: Viewport
    private(set) var heading = 0.0
    private(set) var pitch = tiltedPitch
    /// False after the user pans, zooms or rotates the map; true again after re-center.
    private(set) var isTracking = true
    @ObservationIgnored private var center: CLLocationCoordinate2D
    @ObservationIgnored private var zoom = defaultZoom

    /// Starts already on the trail. Starting from the style's world view made the first camera
    /// updates report zoom 0, so later re-centering stayed zoomed out over a dark globe.
    init(start: CLLocationCoordinate2D, bearing: Double = 0) {
        center = start
        heading = bearing
        viewport = .camera(center: start, zoom: Self.defaultZoom, bearing: bearing, pitch: Self.tiltedPitch)
    }

    var is3D: Bool { pitch > 10 }

    private var followZoom: Double { max(zoom, Self.minimumFollowZoom) }

    /// Called by the map on every camera change.
    func update(_ state: CameraState) {
        center = state.center
        zoom = Double(state.zoom)
        let bearing = Double(state.bearing)
        if abs(bearing - heading) > 0.5 { heading = bearing }
        let tilt = Double(state.pitch)
        if abs(tilt - pitch) > 0.5 { pitch = tilt }
    }

    /// The user moved the map by hand: stop following until re-center.
    func userMovedMap() {
        isTracking = false
    }

    /// Third-person follow on every update, with no animation, so the map moves together with the hiker.
    /// `bearing` is the direction of travel; zoom and pitch stay as the user left them.
    func track(_ coordinate: CLLocationCoordinate2D, bearing: Double) {
        guard isTracking else { return }
        viewport = .camera(
            center: coordinate,
            zoom: zoom < Self.minimumFollowZoom ? Self.minimumFollowZoom : nil,
            bearing: bearing
        )
    }

    /// Re-center button in simulation: animate back behind the hiker and follow again.
    func center(on coordinate: CLLocationCoordinate2D, bearing: Double) {
        isTracking = true
        withViewportAnimation(.default(maxDuration: 0.6)) {
            viewport = .camera(center: coordinate, zoom: followZoom, bearing: bearing, pitch: pitch)
        }
    }

    /// Shows `coordinate` without following (for "show way back").
    func show(_ coordinate: CLLocationCoordinate2D) {
        isTracking = false
        withViewportAnimation(.default(maxDuration: 0.8)) {
            viewport = .camera(center: coordinate, zoom: max(zoom, 17))
        }
    }

    /// Live hikes: Mapbox moves the camera with the GPS puck, turned to the walking direction (course).
    func followUser() {
        isTracking = true
        withViewportAnimation(.default(maxDuration: 1)) {
            viewport = .followPuck(zoom: followZoom, bearing: .course, pitch: pitch)
        }
    }

    func togglePitch() {
        let newPitch = is3D ? 0 : Self.tiltedPitch
        pitch = newPitch
        withViewportAnimation(.default(maxDuration: 0.6)) {
            if viewport.followPuck != nil {
                viewport = .followPuck(zoom: followZoom, bearing: .course, pitch: newPitch)
            } else {
                viewport = .camera(center: center, zoom: zoom, bearing: heading, pitch: newPitch)
            }
        }
    }
}
