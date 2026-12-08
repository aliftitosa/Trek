//
//  JunctionSite.swift
//  Trek
//
//  Created by Alif Tito Shiddiq ArRosyid on 06/12/26.
//


import Foundation

/// A fork found in the OpenStreetMap path network, before it is placed on the resampled trail.
struct JunctionSite: Sendable {
    let location: GeoPoint
    /// Side paths leaving the route here, each as a short polyline starting at the junction.
    let branches: [[GeoPoint]]
}