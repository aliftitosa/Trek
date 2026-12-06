//
//  TrekDirection.swift
//  Trek
//
//  Created by Alif Tito Shiddiq ArRosyid on 06/12/26.
//


import Foundation

/// Which way the hiker walks the trail: basecamp → summit, or summit → basecamp.
enum TrekDirection: String, Hashable, Sendable {
    case ascent
    case descent
}