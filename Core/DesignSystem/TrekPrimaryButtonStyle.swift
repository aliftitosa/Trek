import SwiftUI

/// Full-width primary button with high-contrast label in light and dark mode.
struct TrekPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 50)
            .foregroundStyle(TrekColor.buttonLabel)
            .background(TrekColor.buttonFill, in: .capsule)
            .opacity(isEnabled ? (configuration.isPressed ? 0.85 : 1) : 0.45)
    }
}

extension ButtonStyle where Self == TrekPrimaryButtonStyle {
    static var trekPrimary: TrekPrimaryButtonStyle { TrekPrimaryButtonStyle() }
}
