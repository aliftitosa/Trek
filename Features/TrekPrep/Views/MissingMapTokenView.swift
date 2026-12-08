//
//  MissingMapTokenView.swift
//  Trek
//
//  Created by Alif Tito Shiddiq ArRosyid on 06/12/26.
//


import SwiftUI

/// Shown instead of the map when `MapboxToken.plist` is missing from the app bundle.
struct MissingMapTokenView: View {
    var body: some View {
        ContentUnavailableView {
            Label("Map not set up", systemImage: "map")
        } description: {
            Text("Add MapboxToken.plist with your Mapbox public token (MBXAccessToken) to Trek/Resources, then run the app again.")
        }
    }
}