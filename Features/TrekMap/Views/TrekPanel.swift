import SwiftUI

/// Bottom sheet during the hike: ETAs, mountain profile and live conditions.
struct TrekPanel: View {
    let viewModel: TrekMapViewModel
    let camera: TrekCameraModel
    @State private var showsReport = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if viewModel.isSimulated {
                    SimulationControls(viewModel: viewModel)
                }

                if let next = viewModel.nextWaypoint {
                    EtaRow(
                        caption: "Next",
                        title: next.name,
                        value: TrekFormat.duration(viewModel.eta(to: next.distance)),
                        detail: "\(TrekFormat.distance(next.distance - viewModel.distanceAlong)) · \(TrekFormat.meters(max(0, next.elevation - viewModel.altitude))) up"
                    )
                    Divider()
                }
                EtaRow(
                    caption: viewModel.destinationTitle,
                    title: TrekFormat.elevation(viewModel.destinationElevation),
                    value: TrekFormat.duration(viewModel.summitETA),
                    detail: "Arrive \(TrekFormat.time(viewModel.summitArrival))"
                )

                if viewModel.isOffTrail {
                    Label("You are \(TrekFormat.meters(viewModel.offTrail)) off the trail", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(TrekColor.warning)
                        .bold()
                } else if viewModel.direction == .descent, let sunset = viewModel.sunset, sunset.timeIntervalSinceNow < 12 * 3_600 {
                    let gap = sunset.timeIntervalSince(viewModel.summitArrival)
                    Label(
                        gap >= 0 ? "Back \(TrekFormat.duration(gap)) before dark" : "You'll arrive after sunset (\(TrekFormat.time(sunset))). Use a headlamp",
                        systemImage: "sunset"
                    )
                    .foregroundStyle(gap >= 0 ? TrekColor.accent : TrekColor.warning)
                } else if viewModel.direction == .ascent, let sunrise = viewModel.sunrise, sunrise.timeIntervalSinceNow < 12 * 3_600 {
                    let gap = sunrise.timeIntervalSince(viewModel.summitArrival)
                    Label(
                        gap >= 0 ? "Summit \(TrekFormat.duration(gap)) before sunrise" : "Summit after sunrise (\(TrekFormat.time(sunrise)))",
                        systemImage: "sunrise"
                    )
                    .foregroundStyle(TrekColor.accent)
                }

                DirectionPointers(viewModel: viewModel, mapHeading: camera.heading)

                TrailProfileView(trail: viewModel.data.trail, conditions: viewModel.conditions, currentDistance: viewModel.distanceAlong)

                Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                    GridRow {
                        PanelTile(
                            caption: "Ground here",
                            value: viewModel.currentCondition?.label ?? "Unknown",
                            detail: viewModel.groundReason,
                            systemImage: viewModel.currentCondition?.symbolName ?? "questionmark.circle",
                            tint: viewModel.currentCondition?.color ?? TrekColor.unknown
                        )
                        PanelTile(
                            caption: "Temperature now",
                            value: viewModel.temperatureNow.map(TrekFormat.temperature) ?? "–",
                            detail: viewModel.feelsLikeNow.map { "Feels like \(TrekFormat.temperature($0))" } ?? "No weather data",
                            systemImage: viewModel.weatherNow?.symbolName ?? "thermometer.medium",
                            tint: TrekColor.accent
                        )
                    }
                    GridRow {
                        PanelTile(
                            caption: "Elevation",
                            value: TrekFormat.elevation(viewModel.altitude),
                            detail: viewModel.direction == .ascent
                                ? "\(TrekFormat.meters(max(0, viewModel.destinationElevation - viewModel.altitude))) to the top"
                                : "\(TrekFormat.meters(max(0, viewModel.altitude - viewModel.destinationElevation))) down to go",
                            systemImage: "mountain.2",
                            tint: TrekColor.accent
                        )
                        PanelTile(
                            caption: "Wind now",
                            value: viewModel.weatherNow.map { "\(Int($0.windSpeed.rounded())) km/h" } ?? "–",
                            detail: viewModel.weatherNow.map { "Rain chance \($0.precipitationProbability)%" } ?? "No weather data",
                            systemImage: "wind",
                            tint: TrekColor.accent
                        )
                    }
                }

                Button("Report trail condition here", systemImage: "exclamationmark.bubble") {
                    showsReport = true
                }
                .buttonStyle(.bordered)
                .frame(maxWidth: .infinity)

                DataAttribution()
            }
            .padding()
        }
        .sheet(isPresented: $showsReport) {
            ReportConditionSheet(viewModel: viewModel)
                .presentationDetents([.medium])
        }
    }
}

/// Moves the simulated hiker by hand: drag the slider or step 100 m.
struct SimulationControls: View {
    let viewModel: TrekMapViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Simulation", systemImage: "hand.draw")
                    .font(.caption.bold())
                    .foregroundStyle(TrekColor.accent)
                Spacer()
                Text("\(TrekFormat.distance(viewModel.distanceAlong)) of \(TrekFormat.distance(viewModel.data.trail.totalDistance))")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(TrekColor.textSecondary)
            }
            HStack(spacing: 12) {
                Button("Back 100 m", systemImage: "minus") {
                    viewModel.simulate(to: viewModel.distanceAlong - 100)
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.bordered)
                Slider(
                    value: Binding(get: { viewModel.distanceAlong }, set: { viewModel.simulate(to: $0) }),
                    in: 0...max(viewModel.data.trail.totalDistance, 1)
                )
                .accessibilityLabel("Position on trail")
                Button("Forward 100 m", systemImage: "plus") {
                    viewModel.simulate(to: viewModel.distanceAlong + 100)
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.bordered)
            }
            if viewModel.canSimulateWrongTurn {
                Button("Try a wrong turn at the next junction", systemImage: "arrow.triangle.branch") {
                    viewModel.simulateWrongTurn()
                }
                .font(.caption)
            }
        }
        .padding(12)
        .background(TrekColor.card, in: .rect(cornerRadius: 14))
    }
}

struct EtaRow: View {
    let caption: String
    let title: String
    let value: String
    let detail: String

    var body: some View {
        HStack(alignment: .lastTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(caption).font(.caption).foregroundStyle(TrekColor.textSecondary)
                Text(title).font(.headline)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(value).font(.title2.bold()).monospacedDigit()
                Text(detail).font(.caption).foregroundStyle(TrekColor.textSecondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct PanelTile: View {
    let caption: String
    let value: String
    let detail: String
    let systemImage: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(caption, systemImage: systemImage)
                .font(.caption.bold())
                .foregroundStyle(tint)
            Text(value).font(.headline)
            Text(detail)
                .font(.caption)
                .foregroundStyle(TrekColor.textSecondary)
                .lineLimit(2)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 92, alignment: .topLeading)
        .background(TrekColor.card, in: .rect(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }
}
