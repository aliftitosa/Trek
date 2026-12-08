//
//  WayBackBanner.swift
//  Trek
//
//  Created by Alif Tito Shiddiq ArRosyid on 06/12/26.
//


import SwiftUI

/// Warning when the hiker took a side path or wandered off: an arrow toward the way back and its distance.
struct WayBackBanner: View {
    let wayBack: WayBack
    /// Arrow angle on screen: bearing to the target minus the map's heading.
    let arrowAngle: Double
    let showWayBack: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: "location.north.fill")
                    .font(.title2)
                    // Card color on the warning color reads in both light and dark mode.
                    .foregroundStyle(TrekColor.card)
                    .rotationEffect(.degrees(arrowAngle))
                    .frame(width: 48, height: 48)
                    .background(TrekColor.warning, in: .circle)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(wayBack.title)
                        .font(.headline)
                        .foregroundStyle(TrekColor.warning)
                    Text(wayBack.detail)
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            Button("Show way back", systemImage: "point.topleft.down.to.point.bottomright.curvepath", action: showWayBack)
                .buttonStyle(.bordered)
                .font(.subheadline)
        }
        .padding(12)
        .background(TrekColor.card, in: .rect(cornerRadius: 18))
        .shadow(color: .black.opacity(0.25), radius: 8, y: 3)
        .accessibilityElement(children: .contain)
    }
}