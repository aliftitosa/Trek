//
//  OfflineMapState.swift
//  Trek
//
//  Created by Alif Tito Shiddiq ArRosyid on 06/12/26.
//


import Foundation

/// Whether the satellite map and terrain for one mountain are stored on the device.
enum OfflineMapState: Equatable, Sendable {
    case unknown
    case notDownloaded
    /// Fraction from 0 to 1.
    case downloading(Double)
    case ready
    case failed(String)
}