//
//  RoutedPath.swift
//  Trek
//
//  Created by Alif Tito Shiddiq ArRosyid on 06/12/26.
//


import Foundation

/// The shortest walkable route through OpenStreetMap paths, plus the forks along it.
struct RoutedPath: Sendable {
    let path: [GeoPoint]
    let junctions: [JunctionSite]
}