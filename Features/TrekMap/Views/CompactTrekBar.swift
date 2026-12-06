import SwiftUI

/// Shown when the panel is dragged away: the essentials in one card, tap to open the full panel.
struct CompactTrekBar: View {
    let viewModel: TrekMapViewModel
    let expand: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Button(action: expand) {
                HStack(spacing: 14) {
                    if let next = viewModel.nextWaypoint, next != viewModel.data.trail.waypoints.last {
                        CompactValue(caption: next.name, value: TrekFormat.duration(viewModel.eta(to: next.distance)))
                    }
                    CompactValue(caption: viewModel.destinationTitle, value: TrekFormat.duration(viewModel.summitETA))
                    Spacer(minLength: 0)
                    Label(viewModel.currentCondition?.label ?? "Unknown", systemImage: viewModel.currentCondition?.symbolName ?? "questionmark.circle")
                        .font(.caption.bold())
                        .foregroundStyle(viewModel.currentCondition?.color ?? TrekColor.unknown)
                        .lineLimit(1)
                    if let temperature = viewModel.temperatureNow {
                        Text(TrekFormat.temperature(temperature))
                            .font(.subheadline.bold())
                            .monospacedDigit()
                    }
                    Image(systemName: "chevron.up")
                        .font(.footnote.bold())
                        .foregroundStyle(TrekColor.textSecondary)
                }
                .foregroundStyle(Color.primary)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Shows the full trek panel")

            if viewModel.isSimulated {
                SimulationControls(viewModel: viewModel)
            }
        }
        .padding(14)
        .background(TrekColor.card, in: .rect(cornerRadius: 20))
        .shadow(color: .black.opacity(0.25), radius: 8, y: 3)
    }
}

struct CompactValue: View {
    let caption: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(caption)
                .font(.caption2)
                .foregroundStyle(TrekColor.textSecondary)
                .lineLimit(1)
            Text(value)
                .font(.headline)
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}
