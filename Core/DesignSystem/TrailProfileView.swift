import SwiftUI

/// Side view of the mountain along the trail: a filled silhouette, the path colored
/// by ground condition, named stops, and an optional "You" marker. No chart axes.
struct TrailProfileView: View {
    let trail: Trail
    let conditions: [GroundCondition?]
    var currentDistance: Double?

    var body: some View {
        Canvas { context, size in
            draw(in: &context, size: size)
        }
        .frame(height: 240)
        .accessibilityElement()
        .accessibilityLabel(accessibilitySummary)
    }

    /// Label band: up to three staggered rows so close stops don't overlap.
    private static let labelRows = 3
    private static let rowHeight: CGFloat = 30

    private var accessibilitySummary: String {
        let range = trail.elevationRange
        let stops = trail.waypoints.map { "\($0.name) at \(TrekFormat.elevation($0.elevation))" }.joined(separator: ", ")
        return "Trail profile: \(TrekFormat.distance(trail.totalDistance)), climbing from \(TrekFormat.elevation(range.lowerBound)) to \(TrekFormat.elevation(range.upperBound)). Stops: \(stops)."
    }

    /// "Pos 2 Canggal Walangan" becomes "Pos 2"; long names are cut so labels stay readable.
    static func shortName(_ waypoint: Waypoint, isSummit: Bool) -> String {
        if isSummit { return "Summit" }
        if waypoint.name.hasPrefix("Basecamp") { return "Basecamp" }
        let words = waypoint.name.split(separator: " ")
        if let first = words.first, first.lowercased() == "pos", words.count > 1 {
            return "Pos \(words[1])"
        }
        return waypoint.name.count > 14 ? "\(waypoint.name.prefix(13))…" : waypoint.name
    }

    private func draw(in context: inout GraphicsContext, size: CGSize) {
        let points = trail.points
        guard points.count > 1, trail.totalDistance > 0 else { return }
        let top = CGFloat(Self.labelRows) * Self.rowHeight + 10
        let bottom: CGFloat = 22
        let plotHeight = size.height - top - bottom
        let range = trail.elevationRange
        let span = max(range.upperBound - range.lowerBound, 1)

        func position(_ distance: Double, _ elevation: Double) -> CGPoint {
            CGPoint(
                x: CGFloat(distance / trail.totalDistance) * size.width,
                y: top + CGFloat(1 - (elevation - range.lowerBound) / span) * plotHeight
            )
        }

        // Mountain silhouette.
        var silhouette = Path()
        silhouette.move(to: CGPoint(x: 0, y: size.height - bottom))
        for point in points { silhouette.addLine(to: position(point.distance, point.elevation)) }
        silhouette.addLine(to: CGPoint(x: size.width, y: size.height - bottom))
        silhouette.closeSubpath()
        context.fill(
            silhouette,
            with: .linearGradient(
                Gradient(colors: [TrekColor.profileFill.opacity(0.55), TrekColor.profileFill.opacity(0.08)]),
                startPoint: CGPoint(x: 0, y: top),
                endPoint: CGPoint(x: 0, y: size.height - bottom)
            )
        )

        // Trail line, colored by condition.
        let style = StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
        for index in 1..<points.count {
            var segment = Path()
            segment.move(to: position(points[index - 1].distance, points[index - 1].elevation))
            segment.addLine(to: position(points[index].distance, points[index].elevation))
            let condition = conditions[safe: index] ?? nil
            context.stroke(segment, with: .color(condition?.color ?? TrekColor.unknown), style: style)
        }

        // Stops: dot on the trail, label (name + elevation) in a band above, joined by a dashed leader.
        var rowEnds = [CGFloat](repeating: -.infinity, count: Self.labelRows)
        for waypoint in trail.waypoints {
            let point = position(waypoint.distance, waypoint.elevation)
            let isSummit = waypoint.name == "Summit"
            let tint = isSummit ? TrekColor.summit : TrekColor.accent

            let name = context.resolve(Text(Self.shortName(waypoint, isSummit: isSummit)).font(.caption2.bold()).foregroundStyle(Color.primary))
            let height = context.resolve(Text(TrekFormat.elevation(waypoint.elevation)).font(.caption2).foregroundStyle(TrekColor.textSecondary))
            let width = max(name.measure(in: size).width, height.measure(in: size).width)
            let centerX = min(max(point.x, width / 2), size.width - width / 2)

            // First row where this label does not overlap the previous one; otherwise the emptiest row.
            let row = rowEnds.firstIndex { $0 + 6 <= centerX - width / 2 }
                ?? rowEnds.indices.min { rowEnds[$0] < rowEnds[$1] } ?? 0
            rowEnds[row] = centerX + width / 2
            let labelTop = CGFloat(row) * Self.rowHeight

            var leader = Path()
            leader.move(to: CGPoint(x: point.x, y: labelTop + Self.rowHeight - 2))
            leader.addLine(to: point)
            context.stroke(leader, with: .color(TrekColor.textSecondary.opacity(0.6)), style: StrokeStyle(lineWidth: 1, dash: [2, 3]))

            context.draw(name, at: CGPoint(x: centerX, y: labelTop), anchor: .top)
            context.draw(height, at: CGPoint(x: centerX, y: labelTop + 13), anchor: .top)

            let radius: CGFloat = isSummit ? 6 : 4.5
            let dot = Path(ellipseIn: CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
            context.fill(dot, with: .color(TrekColor.card))
            context.stroke(dot, with: .color(tint), lineWidth: 2.5)
        }

        // Distance along the bottom (elevations are already on the stop labels).
        context.draw(
            Text("0 km").font(.caption2).foregroundStyle(TrekColor.textSecondary),
            at: CGPoint(x: 0, y: size.height - 4), anchor: .bottomLeading
        )
        context.draw(
            Text(TrekFormat.distance(trail.totalDistance)).font(.caption2).foregroundStyle(TrekColor.textSecondary),
            at: CGPoint(x: size.width, y: size.height - 4), anchor: .bottomTrailing
        )

        // You are here.
        if let currentDistance {
            let elevation = trail.interpolated(at: currentDistance).elevation
            let point = position(currentDistance, elevation)
            var guide = Path()
            guide.move(to: CGPoint(x: point.x, y: point.y))
            guide.addLine(to: CGPoint(x: point.x, y: size.height - bottom))
            context.stroke(guide, with: .color(TrekColor.accent), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
            let marker = Path(ellipseIn: CGRect(x: point.x - 8, y: point.y - 8, width: 16, height: 16))
            context.fill(marker, with: .color(TrekColor.accent))
            context.stroke(marker, with: .color(TrekColor.card), lineWidth: 3)
            context.draw(
                Text("You").font(.caption2.bold()).foregroundStyle(TrekColor.accent),
                at: CGPoint(x: point.x, y: point.y + 12), anchor: .top
            )
        }
    }
}
