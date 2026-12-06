import SwiftUI

struct OnboardingView: View {
    let onFinish: () -> Void

    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            TrekLogo()
                .frame(width: 112, height: 112)
                .shadow(color: .black.opacity(0.2), radius: 20, y: 10)
            VStack(spacing: 6) {
                Text("Trek")
                    .font(.largeTitle.bold())
                Text("Know the trail before you step on it.")
                    .foregroundStyle(TrekColor.textSecondary)
            }
            VStack(alignment: .leading, spacing: 18) {
                FeatureRow(title: "Contour map with your position", systemImage: "map")
                FeatureRow(title: "Times based on your own pace", systemImage: "timer")
                FeatureRow(title: "Mountain weather and ground", systemImage: "cloud.sun.rain")
            }
            .trekCard()
            Spacer()
            Button("Get Started", action: onFinish)
                .buttonStyle(.trekPrimary)
        }
        .padding()
        .background(MountainBackground())
    }
}

struct FeatureRow: View {
    let title: String
    let systemImage: String

    var body: some View {
        Label {
            Text(title).font(.headline)
        } icon: {
            Image(systemName: systemImage)
                .foregroundStyle(TrekColor.accent)
                .frame(width: 44, height: 44)
                .background(TrekColor.accent.opacity(0.12), in: .rect(cornerRadius: 12))
        }
    }
}

#Preview {
    OnboardingView {}
}
