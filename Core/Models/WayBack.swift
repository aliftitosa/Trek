//
//  WayBack.swift
//  Trek
//
//  Created by Alif Tito Shiddiq ArRosyid on 06/12/26.
//


import Foundation

/// Where to walk to get back on the trail, shown when the hiker took a wrong turn or wandered off.
struct WayBack: Equatable, Sendable {
    let title: String
    let detail: String
    let target: GeoPoint
    let distance: Double
}