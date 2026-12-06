import MapKit
import SwiftData
import SwiftUI

struct MountainDetailView: View {
    let mountain: Mountain
    @Environment(MountainDataStore.self) private var store
    @Environment(PaceStore.self) private var pace
    @Environment(AppRouter.self) private var router
    @Query(sort: \ConditionReport.createdAt, order: .reverse) private var reports: [ConditionReport]
    @State private var viewModel: MountainDetailViewModel?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                SummitHeroMap(mountain: mountain)
                MountainHeader(mountain: mountain)
                if let viewModel {
                    DetailContent(viewModel: viewModel)
                }
            }
            .padding(.horizontal)
            .padding(.bottom)
        }
        .background(MountainBackground())
        .navigationTitle(mountain.name)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            Button("Ready to Hike") {
                router.push(.prep(mountainID: mountain.id))
            }
            .buttonStyle(.trekPrimary)
            .disabled(viewModel?.data == nil)
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
        .task {
            if viewModel == nil {
                viewModel = MountainDetailViewModel(mountain: mountain, store: store, pace: pace)
            }
            viewModel?.apply(reports: snapshots)
            await viewModel?.load()
        }
        .onChange(of: reports.count) {
            viewModel?.apply(reports: snapshots)
        }
    }

    private var snapshots: [ReportSnapshot] {
        reports.filter { $0.mountainID == mountain.id }.map(\.snapshot)
    }
}

/// Satellite 3D view of the summit. Nothing is drawn over the map, so the Apple Maps
/// logo and legal link (bottom-left) stay clear.
struct SummitHeroMap: View {
    let mountain: Mountain

    var body: some View {
        Map(
            initialPosition: .camera(MapCamera(centerCoordinate: mountain.summit.coordinate, distance: 4_500, heading: 200, pitch: 65)),
            interactionModes: []
        )
        .mapStyle(.imagery(elevation: .realistic))
        .frame(height: 240)
        .clipShape(.rect(cornerRadius: 24))
        .accessibilityLabel("Satellite view of \(mountain.name)")
    }
}

struct MountainHeader: View {
    let mountain: Mountain

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(mountain.name)
                .font(.largeTitle.bold())
            Label("\(mountain.region) · \(TrekFormat.elevation(mountain.summitElevation))", systemImage: "mappin.and.ellipse")
                .font(.subheadline)
                .foregroundStyle(TrekColor.textSecondary)
            if let trailhead = mountain.trailheads.first {
                Text("via \(trailhead.name)")
                    .font(.subheadline.bold())
                    .foregroundStyle(TrekColor.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(TrekColor.card, in: .capsule)
            }
        }
    }
}

struct DetailContent: View {
    let viewModel: MountainDetailViewModel

    var body: some View {
        switch viewModel.phase {
        case .idle:
            ProgressView().frame(maxWidth: .infinity).trekCard()
        case .loading(let step):
            ProgressView(step).frame(maxWidth: .infinity).trekCard()
        case .failed(let message):
            ContentUnavailableView {
                Label("Couldn't load the trail", systemImage: "wifi.exclamationmark")
            } description: {
                Text(message)
            } actions: {
                Button("Try again") {
                    Task { await viewModel.retry() }
                }
            }
            .trekCard()
        case .loaded:
            if let data = viewModel.data {
                LoadedDetail(viewModel: viewModel, data: data)
            }
        }
    }
}

struct LoadedDetail: View {
    let viewModel: MountainDetailViewModel
    let data: MountainData

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                StatItem(systemImage: "clock", value: viewModel.estimatedDuration.map(TrekFormat.duration) ?? "–", caption: viewModel.durationCaption)
                StatItem(systemImage: "point.topleft.down.to.point.bottomright.curvepath", value: TrekFormat.distance(data.trail.totalDistance), caption: "distance")
                StatItem(systemImage: "arrow.up.forward", value: TrekFormat.meters(data.trail.ascent), caption: "climb")
            }
            .trekCard()

            MountainWeatherCard(viewModel: viewModel)
            TrailConditionCard(viewModel: viewModel, trail: data.trail)
            DataAttribution()
        }
    }
}

struct MountainWeatherCard: View {
    let viewModel: MountainDetailViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Mountain weather now")
                .font(.headline)
            if let now = viewModel.summitNow {
                HStack(alignment: .center, spacing: 14) {
                    Image(systemName: now.symbolName)
                        .symbolRenderingMode(.multicolor)
                        .font(.largeTitle)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(TrekFormat.temperature(now.temperature)) at the summit")
                            .font(.title3.bold())
                        Text("\(now.summary) · feels like \(TrekFormat.temperature(now.apparentTemperature))")
                            .font(.subheadline)
                            .foregroundStyle(TrekColor.textSecondary)
                    }
                }
                Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 10) {
                    GridRow {
                        InfoItem(systemImage: "wind", text: "Wind \(Int(now.windSpeed.rounded())) km/h")
                        InfoItem(systemImage: "thermometer.low", text: "Basecamp \(viewModel.basecampTemperature.map(TrekFormat.temperature) ?? "–")")
                    }
                    GridRow {
                        InfoItem(systemImage: "sunrise", text: "Sunrise \(viewModel.sunrise.map(TrekFormat.time) ?? "–")")
                        InfoItem(systemImage: "sunset", text: "Sunset \(viewModel.sunset.map(TrekFormat.time) ?? "–")")
                    }
                }
                InfoItem(systemImage: "cloud.rain", text: viewModel.rainOutlook)
            } else {
                Text("Weather is not available offline yet.")
                    .foregroundStyle(TrekColor.textSecondary)
            }
        }
        .trekCard()
    }
}

struct TrailConditionCard: View {
    let viewModel: MountainDetailViewModel
    let trail: Trail

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Trail condition today")
                .font(.headline)
            if let headline = viewModel.groundHeadline {
                HStack(spacing: 12) {
                    Image(systemName: headline.condition.symbolName)
                        .font(.title2)
                        .foregroundStyle(headline.condition.color)
                        .frame(width: 44, height: 44)
                        .background(headline.condition.color.opacity(0.15), in: .circle)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(headline.title).font(.title3.bold())
                        if let reason = viewModel.groundReason {
                            Text(reason)
                                .font(.subheadline)
                                .foregroundStyle(TrekColor.textSecondary)
                        }
                    }
                }
            }
            TrailProfileView(trail: trail, conditions: viewModel.conditions)
            ConditionLegend(conditions: viewModel.conditions)
        }
        .trekCard()
    }
}

/// Legend for the conditions that actually appear on the trail.
struct ConditionLegend: View {
    let conditions: [GroundCondition?]

    var body: some View {
        let present = GroundCondition.allCases.filter { conditions.contains($0) }
        HStack(spacing: 14) {
            ForEach(present) { condition in
                HStack(spacing: 6) {
                    Capsule().fill(condition.color).frame(width: 16, height: 5)
                    Text(condition.label)
                        .font(.caption)
                        .foregroundStyle(TrekColor.textSecondary)
                }
            }
        }
    }
}

struct InfoItem: View {
    let systemImage: String
    let text: String

    var body: some View {
        Label {
            Text(text).font(.subheadline)
        } icon: {
            Image(systemName: systemImage).foregroundStyle(TrekColor.accent)
        }
    }
}

struct StatItem: View {
    let systemImage: String
    let value: String
    let caption: String

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: systemImage)
                .font(.title3)
                .foregroundStyle(TrekColor.accent)
                .accessibilityHidden(true)
            Text(value).font(.headline).monospacedDigit()
            Text(caption).font(.caption).foregroundStyle(TrekColor.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}
