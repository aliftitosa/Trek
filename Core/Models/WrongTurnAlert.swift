//
//  WrongTurnAlert.swift
//  Trek
//
//  Created by Alif Tito Shiddiq ArRosyid on 06/12/26.
//


import Foundation

/// The hiker left the trail on a side path at `junction`.
struct WrongTurnAlert: Equatable, Sendable {
    let junction: Junction
    /// Straight-line meters back to the junction.
    let distanceBack: Double
}