//
//  DirectionPointers.swift
//  Trek
//
//  Created by Alif Tito Shiddiq ArRosyid on 06/12/26.
//


import SwiftUI

/// Straight-line direction and distance to the next stop, the destination and the start.
/// Arrows are relative to the map, so "up" is the direction the map is facing.
struct DirectionPointers: View {
    let viewModel: TrekMapViewModel
    let mapHeading: Double

    var body: some View {
        let trail = viewModel.data.trail
        HStack(spacing: 8) {
            if let next = viewModel.nextWaypoint, next != trail.waypoints.last {
                Pointer(title: next.name, target: next.location, viewModel: viewModel, mapHeading: mapHeading)
            }
            if let end = trail.points.last {
                Pointer(title: viewModel.destinationTitle, target: end.location, viewModel: viewModel, mapHeading: mapHeading)
            }
            if let start = trail.points.first {
                Pointer(title: "Start", target: start.location, viewModel: viewModel, mapHeading: mapHeading)
            }
        }
    }
}

struct Pointer: View {
    let title: String
    let target: GeoPoint
    let viewModel: TrekMapViewModel
    let mapHeading: Double

    var body: some View {
        let distance = viewModel.userPoint.map { GeoMath.distance($0, target) } ?? 0
        let angle = (viewModel.bearing(to: target) ?? 0) - mapHeading
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: "location.north.fill")
                    .font(.caption)
                    .foregroundStyle(TrekColor.accent)
                    .rotationEffect(.degrees(angle))
                    .accessibilityHidden(true)
                Text(TrekFormat.distance(distance))
                    .font(.subheadline.bold())
                    .monospacedDigit()
            }
            Text(title)
                .font(.caption2)
                .foregroundStyle(TrekColor.textSecondary)
                .lineLimit(1)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TrekColor.card, in: .rect(cornerRadius: 12))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(TrekFormat.distance(distance)) straight line")
    }
}