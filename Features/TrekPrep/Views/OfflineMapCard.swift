//
//  OfflineMapCard.swift
//  Trek
//
//  Created by Alif Tito Shiddiq ArRosyid on 06/12/26.
//


import SwiftUI

/// Downloads the satellite map and terrain for this mountain while there is still signal at the basecamp.
struct OfflineMapCard: View {
    let mountainID: String
    let trail: Trail
    @Environment(OfflineMapStore.self) private var offlineMaps

    var body: some View {
        let state = offlineMaps.state(for: mountainID)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Label("Offline map", systemImage: "arrow.down.circle")
                    .font(.headline)
                Spacer()
                StatusText(state: state)
            }
            Text("Satellite map, 3D terrain and trail data stay on your phone, so the map works with no signal on the mountain.")
                .font(.caption)
                .foregroundStyle(TrekColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            switch state {
            case .downloading(let fraction):
                ProgressView(value: fraction)
                    .accessibilityLabel("Download progress")
                Button("Cancel", role: .cancel) {
                    offlineMaps.cancel(mountainID: mountainID)
                }
            case .ready:
                Button("Remove download", systemImage: "trash", role: .destructive) {
                    offlineMaps.remove(mountainID: mountainID)
                }
                .font(.subheadline)
            case .unknown, .notDownloaded, .failed:
                Button("Download for offline", systemImage: "arrow.down.to.line") {
                    offlineMaps.download(mountainID: mountainID, trail: trail)
                }
                .buttonStyle(.bordered)
                .disabled(!MapboxSetup.isConfigured)
            }
        }
        .trekCard()
        .task {
            offlineMaps.refresh()
        }
    }
}

struct StatusText: View {
    let state: OfflineMapState

    var body: some View {
        switch state {
        case .ready:
            Label("Ready offline", systemImage: "checkmark.circle.fill")
                .font(.caption.bold())
                .foregroundStyle(TrekColor.accent)
        case .downloading(let fraction):
            Text(fraction, format: .percent.precision(.fractionLength(0)))
                .font(.caption.bold())
                .monospacedDigit()
        case .failed(let message):
            Text(message)
                .font(.caption)
                .foregroundStyle(TrekColor.warning)
                .lineLimit(2)
        case .unknown, .notDownloaded:
            Text(MapboxSetup.isConfigured ? "Not downloaded" : "Map not set up")
                .font(.caption)
                .foregroundStyle(TrekColor.textSecondary)
        }
    }
}
