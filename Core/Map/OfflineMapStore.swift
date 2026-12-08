import Foundation
import MapboxMaps
import Observation

/// Downloads and tracks the offline map (satellite style + terrain) for each mountain with Mapbox `TileStore`.
/// Lives for the whole app, so the download callbacks hold it strongly.
@MainActor
@Observable
final class OfflineMapStore {
    /// Satellite imagery with village, road and place labels.
    static let style = StyleURI.satelliteStreets
    /// Elevation tiles that give the map its 3D terrain.
    static let terrainTileset = "mapbox://mapbox.mapbox-terrain-dem-v1"
    /// Extra area around the trail, so the hiker still sees the map a little off the route.
    static let margin = 1_500.0

    private(set) var states: [String: OfflineMapState] = [:]
    @ObservationIgnored private var offlineManager: OfflineManager?
    @ObservationIgnored private var downloads: [String: Cancelable] = [:]

    func state(for mountainID: String) -> OfflineMapState {
        states[mountainID] ?? .unknown
    }

    /// Reads which regions are already on the device.
    func refresh() {
        guard MapboxSetup.isConfigured else { return }
        TileStore.default.allTileRegions { result in
            let ids = (try? result.get())?.map(\.id) ?? []
            Task { @MainActor in
                self.applyStoredRegions(ids)
            }
        }
    }

    func download(mountainID: String, trail: Trail) {
        guard MapboxSetup.isConfigured else {
            states[mountainID] = .failed("Mapbox token is missing")
            return
        }
        if case .downloading = state(for: mountainID) { return }

        let manager = offlineManager ?? OfflineManager()
        offlineManager = manager
        guard
            let stylePack = StylePackLoadOptions(glyphsRasterizationMode: .ideographsRasterizedLocally, metadata: ["mountain": mountainID], acceptExpired: true),
            let options = TileRegionLoadOptions(
                geometry: Self.area(around: trail),
                // Mapbox refuses a style package that also lists extra tilesets,
                // so the style (with its package) and the terrain tiles are two descriptors.
                descriptors: [
                    manager.createTilesetDescriptor(for: TilesetDescriptorOptions(
                        styleURI: Self.style,
                        zoomRange: 0...16,
                        tilesets: nil,
                        stylePackOptions: stylePack
                    )),
                    manager.createTilesetDescriptor(for: TilesetDescriptorOptions(
                        styleURI: Self.style,
                        zoomRange: 0...14,
                        tilesets: [Self.terrainTileset]
                    ))
                ],
                metadata: ["mountain": mountainID],
                acceptExpired: true
            )
        else {
            states[mountainID] = .failed("Could not prepare the download")
            return
        }

        states[mountainID] = .downloading(0)
        downloads[mountainID] = TileStore.default.loadTileRegion(forId: Self.regionID(mountainID), loadOptions: options) { progress in
            let total = Double(progress.requiredResourceCount)
            let fraction = total > 0 ? Double(progress.completedResourceCount) / total : 0
            Task { @MainActor in
                self.updateProgress(mountainID, fraction: fraction)
            }
        } completion: { result in
            let failure: String?
            switch result {
            case .success:
                failure = nil
            case .failure(let error):
                failure = error.localizedDescription
            }
            Task { @MainActor in
                self.finish(mountainID, failure: failure)
            }
        }
    }

    func cancel(mountainID: String) {
        downloads[mountainID]?.cancel()
        downloads[mountainID] = nil
        states[mountainID] = .notDownloaded
    }

    func remove(mountainID: String) {
        cancel(mountainID: mountainID)
        TileStore.default.removeTileRegion(forId: Self.regionID(mountainID))
        states[mountainID] = .notDownloaded
    }

    // MARK: Private

    private func applyStoredRegions(_ ids: [String]) {
        let stored = Set(ids)
        for (mountainID, state) in states where state == .unknown || state == .ready {
            states[mountainID] = stored.contains(Self.regionID(mountainID)) ? .ready : .notDownloaded
        }
        for id in stored where id.hasPrefix("trek-") {
            let mountainID = String(id.dropFirst("trek-".count))
            if case .downloading = state(for: mountainID) { continue }
            states[mountainID] = .ready
        }
    }

    private func updateProgress(_ mountainID: String, fraction: Double) {
        guard case .downloading = state(for: mountainID) else { return }
        states[mountainID] = .downloading(min(max(fraction, 0), 1))
    }

    private func finish(_ mountainID: String, failure: String?) {
        downloads[mountainID] = nil
        // A cancelled download already set its own state.
        guard case .downloading = state(for: mountainID) else { return }
        states[mountainID] = failure.map { .failed($0) } ?? .ready
    }

    static func regionID(_ mountainID: String) -> String {
        "trek-\(mountainID)"
    }

    /// Rectangle around the trail plus `margin` on every side.
    static func area(around trail: Trail) -> Geometry {
        let latitudes = trail.points.map(\.location.latitude)
        let longitudes = trail.points.map(\.location.longitude)
        let minLat = latitudes.min() ?? 0
        let maxLat = latitudes.max() ?? 0
        let minLon = longitudes.min() ?? 0
        let maxLon = longitudes.max() ?? 0
        let latMargin = margin / 111_320
        let lonMargin = margin / (111_320 * cos(minLat * .pi / 180))
        let south = minLat - latMargin
        let north = maxLat + latMargin
        let west = minLon - lonMargin
        let east = maxLon + lonMargin
        let ring = [
            CLLocationCoordinate2D(latitude: south, longitude: west),
            CLLocationCoordinate2D(latitude: south, longitude: east),
            CLLocationCoordinate2D(latitude: north, longitude: east),
            CLLocationCoordinate2D(latitude: north, longitude: west),
            CLLocationCoordinate2D(latitude: south, longitude: west)
        ]
        return .polygon(Polygon([ring]))
    }
}
