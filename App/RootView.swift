import SwiftUI

struct RootView: View {
    @AppStorage("hasOnboarded") private var hasOnboarded = false

    var body: some View {
        if hasOnboarded {
            MainNavigationView()
        } else {
            OnboardingView { hasOnboarded = true }
        }
    }
}
