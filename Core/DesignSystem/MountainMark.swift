import SwiftUI

/// The Trek logo line: two peaks drawn as one stroke (same geometry as the app icon).
struct MountainMark: Shape {
    func path(in rect: CGRect) -> Path {
        let points: [CGPoint] = [
            CGPoint(x: 176, y: 764), CGPoint(x: 400, y: 490), CGPoint(x: 480, y: 588),
            CGPoint(x: 612, y: 408), CGPoint(x: 848, y: 764)
        ]
        var path = Path()
        path.addLines(points.map { CGPoint(x: rect.minX + $0.x / 1024 * rect.width, y: rect.minY + $0.y / 1024 * rect.height) })
        return path
    }
}

/// The Trek app icon drawn in SwiftUI, for onboarding and headers.
struct TrekLogo: View {
    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            ZStack {
                RoundedRectangle(cornerRadius: side * 0.225, style: .continuous)
                    .fill(LinearGradient(colors: [TrekColor.logoTop, TrekColor.logoBottom], startPoint: .top, endPoint: .bottom))
                MountainMark()
                    .stroke(.white, style: StrokeStyle(lineWidth: side * 0.0625, lineCap: .round, lineJoin: .round))
                Circle()
                    .fill(TrekColor.logoDot)
                    .frame(width: side * 0.082, height: side * 0.082)
                    .position(x: side * 612 / 1024, y: side * 300 / 1024)
            }
            .frame(width: side, height: side)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
