//
//  TurnDirection.swift
//  Trek
//
//  Created by Alif Tito Shiddiq ArRosyid on 06/12/26.
//


import Foundation

/// Which way the trail goes at a junction, relative to the direction the hiker arrives from.
enum TurnDirection: Equatable, Sendable {
    case straight
    case slightLeft
    case left
    case sharpLeft
    case slightRight
    case right
    case sharpRight

    /// `angle` is the signed change of direction in degrees, positive to the right.
    init(angle: Double) {
        let size = abs(angle)
        let isRight = angle > 0
        switch size {
        case ..<25: self = .straight
        case ..<65: self = isRight ? .slightRight : .slightLeft
        case ..<135: self = isRight ? .right : .left
        default: self = isRight ? .sharpRight : .sharpLeft
        }
    }

    var instruction: String {
        switch self {
        case .straight: "Go straight"
        case .slightLeft: "Bear left"
        case .left: "Turn left"
        case .sharpLeft: "Sharp left"
        case .slightRight: "Bear right"
        case .right: "Turn right"
        case .sharpRight: "Sharp right"
        }
    }

    var systemImage: String {
        switch self {
        case .straight: "arrow.up"
        case .slightLeft: "arrow.up.left"
        case .left: "arrow.turn.up.left"
        case .sharpLeft: "arrow.uturn.left"
        case .slightRight: "arrow.up.right"
        case .right: "arrow.turn.up.right"
        case .sharpRight: "arrow.uturn.right"
        }
    }
}