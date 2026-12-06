import MapKit
import SwiftData
import SwiftUI

struct TrekMapView: View {
    let data: MountainData
    let simulated: Bool
    var direction: TrekDirection = .ascent
    @Environment(PaceStore.self) private var pace
    @Environment(AppRouter.self) private var router
    @Query(sort: \ConditionReport.createdAt, order: .reverse) private var reports: [ConditionReport]
    @State private var viewModel: TrekMapViewModel?
    @State private var camera = TrekCameraModel()
    /// Presented once the screen has finished its push animation (a sheet shown mid-transition can be dropped).
    @State private var showsPanel = false
    @State private var panelReady = false

    var body: some View {
        Group {
            if let viewModel {
                TrekMap(viewModel: viewModel, contours: data.contours, camera: camera)
                    .overlay(alignment: .topTrailing) {
                        TrekMapControls(camera: camera, recenter: recenter)
                            .padding(.trailing, 12)
                            .padding(.top, 8)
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
                TrekPanel(viewModel: viewModel)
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
            if !panelReady {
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
            // In simulation the hiker moves by hand, so keep them in view.
            guard simulated, let point else { return }
            camera.center(on: point.coordinate)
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
        let fallback = (viewModel?.userPoint ?? viewModel?.data.trail.points.first?.location ?? data.trail.center).coordinate
        if simulated {
            camera.center(on: fallback)
        } else {
            camera.followUser(fallback: fallback)
        }
    }

    private var snapshots: [ReportSnapshot] {
        reports.filter { $0.mountainID == data.mountain.id }.map(\.snapshot)
    }
}

struct TrekMap: View {
    let viewModel: TrekMapViewModel
    let contours: [ContourLine]
    @Bindable var camera: TrekCameraModel

    var body: some View {
        Map(position: $camera.position) {
            ForEach(contours) { contour in
                MapPolyline(coordinates: contour.points.map(\.coordinate))
                    .stroke(.white.opacity(contour.isIndex ? 0.55 : 0.3), lineWidth: contour.isIndex ? 1.2 : 0.6)
            }
            // Overlays sit on satellite imagery in both light and dark mode, so the casing is always white.
            MapPolyline(coordinates: viewModel.data.trail.points.map(\.location.coordinate))
                .stroke(.white, lineWidth: 9)
            ForEach(viewModel.segments) { segment in
                MapPolyline(coordinates: segment.points.map(\.coordinate))
                    .stroke(segment.condition?.color ?? TrekColor.unknown, lineWidth: 5)
            }
            ForEach(viewModel.data.trail.waypoints) { waypoint in
                Annotation(waypoint.name, coordinate: waypoint.location.coordinate, anchor: .center) {
                    WaypointDot(isNext: waypoint == viewModel.nextWaypoint)
                }
            }
            ForEach(viewModel.data.trail.waterSources) { water in
                Annotation("Water", coordinate: water.location.coordinate, anchor: .center) {
                    Image(systemName: "drop.fill")
                        .font(.caption2)
                        .foregroundStyle(TrekColor.buttonLabel)
                        .padding(5)
                        .background(TrekColor.accent, in: .circle)
                }
            }
            if viewModel.isSimulated {
                if let point = viewModel.userPoint {
                    Annotation("You", coordinate: point.coordinate, anchor: .center) {
                        HikerDot()
                    }
                }
            } else {
                UserAnnotation()
            }
        }
        // Satellite with 3D terrain and labels: real colors of forest, farm terraces and village roofs.
        .mapStyle(.hybrid(elevation: .realistic, pointsOfInterest: .all))
        .onMapCameraChange(frequency: .continuous) { context in
            camera.update(context.camera)
        }
        .mapControls {
            MapScaleView()
        }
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
