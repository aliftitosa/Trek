import SwiftUI

/// Shown at the summit (then offers the descent) and again back at the basecamp.
struct TrekSummaryView: View {
    let result: TrekResult
    @Environment(AppRouter.self) private var router

    private var isSummit: Bool { result.direction == .ascent }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                TrekLogo()
                    .frame(width: 88, height: 88)
                VStack(spacing: 4) {
                    Text(isSummit ? "You made it to the top!" : "Back at basecamp")
                        .font(.largeTitle.bold())
                        .multilineTextAlignment(.center)
                    Text("\(result.mountainName) · \(TrekFormat.time(result.reachedAt))")
                        .foregroundStyle(TrekColor.textSecondary)
                }
                Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                    GridRow {
                        SummaryStat(caption: "Time", value: TrekFormat.duration(result.duration))
                        SummaryStat(caption: "Distance", value: TrekFormat.distance(result.distance))
                    }
                    GridRow {
                        SummaryStat(caption: "Avg pace", value: TrekFormat.pace(result.secondsPerKilometer))
                        SummaryStat(
                            caption: isSummit ? "Elevation gain" : "Elevation loss",
                            value: TrekFormat.meters(isSummit ? result.elevationGain : result.elevationLoss)
                        )
                    }
                }
                Label(
                    "\(isSummit ? "Climb" : "Descent") rate \(TrekFormat.verticalRate(result.verticalRate))",
                    systemImage: isSummit ? "arrow.up.right" : "arrow.down.right"
                )
                .font(.subheadline.bold())
                .foregroundStyle(TrekColor.accent)

                Text(note)
                    .font(.footnote)
                    .foregroundStyle(TrekColor.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding()
        }
        .background(MountainBackground())
        .navigationBarBackButtonHidden()
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 8) {
                if isSummit {
                    Button("Start Descent", systemImage: "arrow.down.forward") {
                        // Replace the finished climb (map + this summary) so Back doesn't return to it.
                        router.replaceLast(2, with: .trek(mountainID: result.mountainID, simulated: result.wasSimulated, direction: .descent))
                    }
                    .buttonStyle(.trekPrimary)
                    HStack {
                        ShareLink("Share", item: shareText)
                        Spacer()
                        Button("End here") { router.popToRoot() }
                    }
                    .frame(minHeight: 44)
                } else {
                    ShareLink(item: shareText) {
                        Text("Share your hike")
                    }
                    .buttonStyle(.trekPrimary)
                    Button("Done") { router.popToRoot() }
                        .frame(minHeight: 44)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
    }

    private var note: String {
        if result.wasSimulated {
            return "Simulated hike: your saved pace was not changed."
        }
        return isSummit
            ? "Trek saved this climb, so your next time estimates match how you walk. Take a rest, then head down."
            : "Nice work. Stretch your legs and drink some water."
    }

    private var shareText: String {
        let verb = isSummit ? "Reached the top of" : "Hiked back down"
        let vertical = isSummit ? "+\(TrekFormat.meters(result.elevationGain))" : "−\(TrekFormat.meters(result.elevationLoss))"
        return "\(verb) \(result.mountainName): \(TrekFormat.distance(result.distance)) in \(TrekFormat.duration(result.duration)), \(TrekFormat.pace(result.secondsPerKilometer)), \(vertical). #Trek"
    }
}

struct SummaryStat: View {
    let caption: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(caption).font(.caption).foregroundStyle(TrekColor.textSecondary)
            Text(value).font(.title3.bold()).monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .trekCard()
    }
}
