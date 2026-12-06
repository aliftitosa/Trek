import SwiftUI

/// Solid card so text contrast is predictable on top of the mountain background.
struct TrekCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(TrekColor.card, in: .rect(cornerRadius: 20))
            .shadow(color: .black.opacity(0.06), radius: 8, y: 2)
    }
}

extension View {
    func trekCard() -> some View {
        modifier(TrekCard())
    }
}
