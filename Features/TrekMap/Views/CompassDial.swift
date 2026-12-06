import SwiftUI

/// Read-only compass: a dial with "N" and a two-tone needle that turns with the map.
/// The orange tip always points to true north on the map.
struct CompassDial: View {
    let heading: Double
    var size: CGFloat = 56

    var body: some View {
        ZStack {
            Circle()
                .fill(TrekColor.card)
            Circle()
                .stroke(TrekColor.textSecondary.opacity(0.4), lineWidth: 1)
                .padding(4)
            Canvas { context, canvasSize in
                let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
                let length = canvasSize.height * 0.28
                let half = canvasSize.width * 0.09

                var north = Path()
                north.move(to: CGPoint(x: center.x, y: center.y - length))
                north.addLine(to: CGPoint(x: center.x + half, y: center.y))
                north.addLine(to: CGPoint(x: center.x - half, y: center.y))
                north.closeSubpath()
                context.fill(north, with: .color(TrekColor.summit))

                var south = Path()
                south.move(to: CGPoint(x: center.x, y: center.y + length))
                south.addLine(to: CGPoint(x: center.x + half, y: center.y))
                south.addLine(to: CGPoint(x: center.x - half, y: center.y))
                south.closeSubpath()
                context.fill(south, with: .color(TrekColor.textSecondary))

                let pin = Path(ellipseIn: CGRect(x: center.x - 2.5, y: center.y - 2.5, width: 5, height: 5))
                context.fill(pin, with: .color(TrekColor.card))
            }
            Text("N")
                .font(.system(.caption, design: .rounded).bold())
                .foregroundStyle(TrekColor.summit)
                .offset(y: -size * 0.36)
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(-heading))
        .shadow(color: .black.opacity(0.2), radius: 4, y: 2)
        .accessibilityElement()
        .accessibilityLabel("Compass")
        .accessibilityValue("Map facing \(Int(heading.rounded())) degrees")
    }
}
