//
//  Junction.swift
//  Trek
//
//  Created by Alif Tito Shiddiq ArRosyid on 06/12/26.
//


import Foundation

/// A fork on the trail: the trail continues one way, the `branches` lead somewhere else.
struct Junction: Hashable, Identifiable, Sendable {
    /// Meters along the trail.
    let distance: Double
    let location: GeoPoint
    /// Side paths, each traced about 60 m from the junction.
    let branches: [[GeoPoint]]

    var id: Int { Int(distance.rounded()) }
}