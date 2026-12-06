import SwiftUI

/// Sky-to-meadow gradient with two ridge silhouettes, adapting to light and dark mode.
struct MountainBackground: View {
    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(
                colors: [TrekColor.skyTop, TrekColor.skyMid, TrekColor.meadow],
                startPoint: .top,
                endPoint: .bottom
            )
            RidgeShape(peaks: [0.55, 0.35, 0.6, 0.25, 0.5, 0.4])
                .fill(TrekColor.ridgeFar)
                .frame(height: 220)
                .offset(y: 150)
            RidgeShape(peaks: [0.7, 0.45, 0.65, 0.3, 0.6])
                .fill(TrekColor.ridgeNear.opacity(0.55))
                .frame(height: 220)
                .offset(y: 200)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// A soft mountain ridge. `peaks` are heights (0 = top, 1 = bottom) spread evenly across.
struct RidgeShape: Shape {
    let peaks: [CGFloat]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard peaks.count > 1 else { return path }
        let step = rect.width / CGFloat(peaks.count - 1)
        let points = peaks.enumerated().map { index, height in
            CGPoint(x: rect.minX + CGFloat(index) * step, y: rect.minY + height * rect.height)
        }
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: points[0])
        for index in 1..<points.count {
            let previous = points[index - 1]
            let current = points[index]
            let mid = CGPoint(x: (previous.x + current.x) / 2, y: min(previous.y, current.y) - rect.height * 0.08)
            path.addQuadCurve(to: current, control: mid)
        }
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
