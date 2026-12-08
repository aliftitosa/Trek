//
//  MapHeadsUp.swift
//  Trek
//
//  Created by Alif Tito Shiddiq ArRosyid on 06/12/26.
//


import SwiftUI

/// Top-of-map guidance: the way back when off the trail, otherwise the next junction.
struct MapHeadsUp: View {
    let viewModel: TrekMapViewModel
    let camera: TrekCameraModel

    var body: some View {
        if let wayBack = viewModel.wayBack {
            WayBackBanner(
                wayBack: wayBack,
                arrowAngle: (viewModel.bearing(to: wayBack.target) ?? 0) - camera.heading
            ) {
                camera.show(wayBack.target.coordinate)
            }
            .transition(.move(edge: .top).combined(with: .opacity))
        } else if let junction = viewModel.nextJunction {
            JunctionCard(
                turn: viewModel.turn(at: junction),
                distance: max(0, junction.distance - viewModel.distanceAlong),
                sidePaths: junction.branches.count
            )
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }
}