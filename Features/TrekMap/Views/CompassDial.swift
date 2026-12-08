import SwiftUI

/// Read-only compass like a watch face: the tick ring and the red north marker turn with the map,
/// and the letter in the middle says which way the map is facing (N, NE, E, …).
struct CompassDial: View {
    let heading: Double
    var size: CGFloat = 60

    private static let directions = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]

    /// Cardinal or intercardinal direction the top of the map points to.
    private var facing: String {
        let normalized = (heading.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
        let index = Int((normalized + 22.5) / 45) % 8
        return Self.directions[index]
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(.black.opacity(0.6))
            Canvas { context, canvasSize in
                let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
                let outer = canvasSize.width / 2 - 4
                // 24 ticks, one every 15 degrees; the ones on N, E, S and W are longer and brighter.
                for step in 0..<24 {
                    let isCardinal = step % 6 == 0
                    let angle = Double(step) * 15 * .pi / 180
                    let inner = outer - (isCardinal ? 7 : 5)
                    var tick = Path()
                    tick.move(to: CGPoint(x: center.x + sin(angle) * inner, y: center.y - cos(angle) * inner))
                    tick.addLine(to: CGPoint(x: center.x + sin(angle) * outer, y: center.y - cos(angle) * outer))
                    context.stroke(
                        tick,
                        with: .color(.white.opacity(isCardinal ? 0.95 : 0.45)),
                        style: StrokeStyle(lineWidth: isCardinal ? 2 : 1.5, lineCap: .round)
                    )
                }
                // Red marker on the ring, pointing to north.
                var marker = Path()
                marker.move(to: CGPoint(x: center.x, y: center.y - outer + 9))
                marker.addLine(to: CGPoint(x: center.x - 5, y: center.y - outer + 1))
                marker.addLine(to: CGPoint(x: center.x + 5, y: center.y - outer + 1))
                marker.closeSubpath()
                context.fill(marker, with: .color(.red))
            }
            .rotationEffect(.degrees(-heading))

            Text(facing)
                .font(.system(.title3, design: .rounded).bold())
                .foregroundStyle(.white)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .padding(.horizontal, 12)
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.3), radius: 4, y: 2)
        .accessibilityElement()
        .accessibilityLabel("Compass")
        .accessibilityValue("Map facing \(facing), \(Int(heading.rounded())) degrees")
    }
}
