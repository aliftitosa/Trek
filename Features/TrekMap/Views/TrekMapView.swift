import MapboxMaps
import SwiftData
import SwiftUI

struct TrekMapView: View {
    let data: MountainData
    let simulated: Bool
    let direction: TrekDirection
    @Environment(PaceStore.self) private var pace
    @Environment(AppRouter.self) private var router
    @Query(sort: \ConditionReport.createdAt, order: .reverse) private var reports: [ConditionReport]
    @State private var viewModel: TrekMapViewModel?
    @State private var camera: TrekCameraModel
    /// Presented once the screen has finished its push animation (a sheet shown mid-transition can be dropped).
    @State private var showsPanel = false
    @State private var panelReady = false

    init(data: MountainData, simulated: Bool, direction: TrekDirection = .ascent) {
        self.data = data
        self.simulated = simulated
        self.direction = direction
        // The hike starts at the basecamp going up, and at the summit going down.
        let trail = direction == .ascent ? data.trail : data.trail.reversed()
        let start = trail.points.first?.location ?? data.trail.center
        let ahead = trail.interpolated(at: min(30, trail.totalDistance)).location
        _camera = State(initialValue: TrekCameraModel(start: start.coordinate, bearing: GeoMath.bearing(start, ahead)))
    }

    var body: some View {
        Group {
            if !MapboxSetup.isConfigured {
                MissingMapTokenView()
            } else if let viewModel {
                TrekMap(viewModel: viewModel, contours: data.contours, camera: camera)
                    .overlay(alignment: .topTrailing) {
                        TrekMapControls(camera: camera, recenter: recenter)
                            .padding(.trailing, 12)
                            .padding(.top, 8)
                    }
                    .overlay(alignment: .top) {
                        MapHeadsUp(viewModel: viewModel, camera: camera)
                            // Clear of the Mapbox logo on the left and our controls on the right.
                            .padding(.top, 40)
                            .padding(.leading, 12)
                            .padding(.trailing, 88)
                    }
                    .sensoryFeedback(trigger: viewModel.arrivedJunctionID) { _, new in
                        new == nil ? nil : .impact(weight: .heavy)
                    }
                    .sensoryFeedback(trigger: viewModel.wrongTurn != nil) { _, isWrong in
                        isWrong ? .error : nil
                    }
                    .overlay(alignment: .bottom) {
                        if panelReady, !showsPanel, viewModel.result == nil {
                            CompactTrekBar(viewModel: viewModel) { showsPanel = true }
                                .padding(.horizontal, 12)
                                .padding(.bottom, 24)
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                    .animation(.snappy, value: showsPanel)
            } else {
                ProgressView()
            }
        }
        .ignoresSafeArea(edges: .bottom)
        .navigationTitle(direction == .ascent ? data.mountain.name : "Descent")
        .navigationBarTitleDisplayMode(.inline)
        // Drag the panel down to hide it; the compact bar keeps the essentials on the map.
        .sheet(isPresented: $showsPanel) {
            if let viewModel {
                TrekPanel(viewModel: viewModel, camera: camera)
                    .presentationDetents([.height(230), .medium, .large])
                    .presentationBackgroundInteraction(.enabled(upThrough: .medium))
                    .presentationDragIndicator(.visible)
            }
        }
        .task {
            if viewModel == nil {
                let model = TrekMapViewModel(data: data, direction: direction, provider: simulated ? nil : LiveLocationProvider(), pace: pace)
                model.apply(reports: snapshots)
                viewModel = model
                recenter()
            }
            if !panelReady, MapboxSetup.isConfigured {
                try? await Task.sleep(for: .milliseconds(400))
                panelReady = true
                showsPanel = true
            }
            await viewModel?.run()
        }
        .onChange(of: reports.count) {
            viewModel?.apply(reports: snapshots)
        }
        .onChange(of: viewModel?.userPoint) { _, point in
            // Simulation: the map moves together with the slider. Live hikes follow the GPS puck instead.
            guard simulated, let point, let viewModel else { return }
            camera.track(point.coordinate, bearing: viewModel.travelBearing)
        }
        .onChange(of: viewModel?.result) { _, result in
            guard let result else { return }
            showsPanel = false
            Task {
                try? await Task.sleep(for: .milliseconds(450))
                router.push(.summary(result))
            }
        }
    }

    private func recenter() {
        if simulated {
            let point = viewModel?.userPoint ?? viewModel?.data.trail.points.first?.location ?? data.trail.center
            camera.center(on: point.coordinate, bearing: viewModel?.travelBearing ?? camera.heading)
        } else {
            camera.followUser()
        }
    }

    private var snapshots: [ReportSnapshot] {
        reports.filter { $0.mountainID == data.mountain.id }.map(\.snapshot)
    }
}

/// Mapbox satellite map with 3D terrain, contours, the trail colored by ground condition, stops and the hiker.
/// Everything here also works offline once the region is downloaded on the Ready to Hike screen.
struct TrekMap: View {
    let viewModel: TrekMapViewModel
    let contours: [ContourLine]
    @Bindable var camera: TrekCameraModel

    var body: some View {
        Map(viewport: $camera.viewport) {
            terrainSource()
            Terrain(sourceId: "trek-terrain")
                .exaggeration(1.2)

            GeoJSONSource(id: "trek-contours-minor")
                .data(.featureCollection(Self.collection(contours.filter { !$0.isIndex })))
            LineLayer(id: "trek-contours-minor", source: "trek-contours-minor")
                .lineColor(UIColor.white)
                .lineOpacity(0.3)
                .lineWidth(0.6)
            GeoJSONSource(id: "trek-contours-index")
                .data(.featureCollection(Self.collection(contours.filter(\.isIndex))))
            LineLayer(id: "trek-contours-index", source: "trek-contours-index")
                .lineColor(UIColor.white)
                .lineOpacity(0.55)
                .lineWidth(1.2)

            // Next 250 m: an orange glow under the trail, like a game route marker.
            let ahead = viewModel.aheadLocations
            if ahead.count > 1 {
                PolylineAnnotation(lineCoordinates: ahead.map(\.coordinate))
                    .lineColor(UIColor(TrekColor.summit))
                    .lineWidth(15)
                    .lineOpacity(0.85)
                    .lineJoin(.round)
            }
            // Overlays sit on satellite imagery in both light and dark mode, so the casing is always white.
            PolylineAnnotation(lineCoordinates: viewModel.data.trail.points.map(\.location.coordinate))
                .lineColor(UIColor.white)
                .lineWidth(9)
                .lineJoin(.round)
            ForEvery(viewModel.segments) { segment in
                PolylineAnnotation(lineCoordinates: segment.points.map(\.coordinate))
                    .lineColor(UIColor(segment.condition?.color ?? TrekColor.unknown))
                    .lineWidth(5)
                    .lineJoin(.round)
            }
            // Trail already walked, dimmed.
            let passed = viewModel.passedLocations
            if passed.count > 1 {
                PolylineAnnotation(lineCoordinates: passed.map(\.coordinate))
                    .lineColor(UIColor(white: 0.75, alpha: 1))
                    .lineWidth(5)
                    .lineJoin(.round)
            }
            // Where the hiker actually walked (breadcrumbs), used to retrace the way back.
            if viewModel.breadcrumbs.count > 1 {
                PolylineAnnotation(lineCoordinates: viewModel.breadcrumbs.map(\.coordinate))
                    .lineColor(UIColor(Color.cyan))
                    .lineWidth(3)
                    .lineJoin(.round)
            }

            // The next fork: side paths in gray with an X, the right way with a check.
            if let junction = viewModel.nextJunction {
                ForEvery(junction.branches.indices, id: \.self) { index in
                    PolylineAnnotation(lineCoordinates: junction.branches[index].map(\.coordinate))
                        .lineColor(UIColor(white: 0.55, alpha: 1))
                        .lineWidth(5)
                        .lineJoin(.round)
                    if let mark = GeoMath.point(along: junction.branches[index], at: 30) {
                        MapViewAnnotation(coordinate: mark.coordinate) {
                            BranchMark(isRightWay: false)
                        }
                        .allowOverlap(true)
                    }
                }
                MapViewAnnotation(coordinate: viewModel.data.trail.interpolated(at: min(junction.distance + 30, viewModel.data.trail.totalDistance)).location.coordinate) {
                    BranchMark(isRightWay: true)
                }
                .allowOverlap(true)
            }

            ForEvery(viewModel.data.trail.waypoints) { waypoint in
                MapViewAnnotation(coordinate: waypoint.location.coordinate) {
                    WaypointDot(isNext: waypoint == viewModel.nextWaypoint)
                }
                .allowOverlap(true)
            }
            ForEvery(viewModel.data.trail.waterSources) { water in
                MapViewAnnotation(coordinate: water.location.coordinate) {
                    Image(systemName: "drop.fill")
                        .font(.caption2)
                        .foregroundStyle(TrekColor.buttonLabel)
                        .padding(5)
                        .background(TrekColor.accent, in: .circle)
                        .accessibilityLabel("Water source")
                }
                .allowOverlap(true)
            }

            if viewModel.isSimulated {
                if let point = viewModel.userPoint {
                    MapViewAnnotation(coordinate: point.coordinate) {
                        HikerDot()
                    }
                    .allowOverlap(true)
                    .priority(10)
                }
            } else {
                Puck2D(bearing: .heading)
                    .showsAccuracyRing(true)
            }
        }
        // Satellite imagery with labels: real colors of forest, farm terraces and village roofs.
        .mapStyle(MapStyle(uri: OfflineMapStore.style))
        .ornamentOptions(OrnamentOptions(
            scaleBar: ScaleBarViewOptions(visibility: .hidden),
            // Our own compass in TrekMapControls never hides.
            compass: CompassViewOptions(visibility: .hidden),
            // Mapbox requires the logo and the attribution ("i") to stay visible; the panel covers the bottom.
            // The logo sits top-left; the "i" sits under our compass and buttons on the right.
            logo: LogoViewOptions(position: .topLeading),
            attributionButton: AttributionButtonOptions(position: .topTrailing, margins: CGPoint(x: 24, y: 180))
        ))
        .onCameraChanged { event in
            camera.update(event.cameraState)
        }
        .gestureHandlers(MapGestureHandlers(onBegin: { _ in
            camera.userMovedMap()
        }))
    }

    private func terrainSource() -> RasterDemSource {
        var source = RasterDemSource(id: "trek-terrain")
        source.url = OfflineMapStore.terrainTileset
        source.tileSize = 514
        source.maxzoom = 14
        return source
    }

    private static func collection(_ lines: [ContourLine]) -> FeatureCollection {
        FeatureCollection(features: lines.map { line in
            Feature(geometry: .lineString(LineString(line.points.map(\.coordinate))))
        })
    }
}

/// Marker 30 m into each way at a fork: check on the trail, X on side paths.
struct BranchMark: View {
    let isRightWay: Bool

    var body: some View {
        Image(systemName: isRightWay ? "checkmark" : "xmark")
            .font(.caption.bold())
            .foregroundStyle(.white)
            .frame(width: 26, height: 26)
            .background(isRightWay ? Color(red: 0.12, green: 0.55, blue: 0.32) : Color(white: 0.35), in: .circle)
            .overlay(Circle().stroke(.white, lineWidth: 2))
            .accessibilityLabel(isRightWay ? "Trail continues here" : "Side path, not the trail")
    }
}

struct WaypointDot: View {
    let isNext: Bool

    var body: some View {
        Circle()
            .fill(.white)
            .frame(width: 14, height: 14)
            .overlay(Circle().stroke(isNext ? TrekColor.summit : TrekColor.accent, lineWidth: 3))
    }
}

struct HikerDot: View {
    var body: some View {
        Image(systemName: "figure.hiking")
            .font(.footnote.bold())
            .foregroundStyle(TrekColor.buttonLabel)
            .frame(width: 30, height: 30)
            .background(TrekColor.buttonFill, in: .circle)
            .overlay(Circle().stroke(.white, lineWidth: 3))
            .background(Circle().fill(.white.opacity(0.25)).frame(width: 60, height: 60))
            .shadow(radius: 3)
            .accessibilityLabel("Your position")
    }
}
