//
//  MapboxSetup.swift
//  Trek
//
//  Created by Alif Tito Shiddiq ArRosyid on 06/12/26.
//


import Foundation
import MapboxMaps

/// Loads the Mapbox public token from `MapboxToken.plist` (kept out of git) before any map is created.
@MainActor
enum MapboxSetup {
    private(set) static var isConfigured = false

    private struct TokenFile: Decodable {
        let token: String

        enum CodingKeys: String, CodingKey {
            case token = "MBXAccessToken"
        }
    }

    static func configure(bundle: Bundle = .main) {
        guard
            let url = bundle.url(forResource: "MapboxToken", withExtension: "plist"),
            let data = try? Data(contentsOf: url),
            let file = try? PropertyListDecoder().decode(TokenFile.self, from: data),
            file.token.hasPrefix("pk.")
        else {
            isConfigured = false
            return
        }
        MapboxOptions.accessToken = file.token
        isConfigured = true
    }
}