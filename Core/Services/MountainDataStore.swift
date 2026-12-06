import Foundation
import Observation
import os

enum LoadPhase: Equatable {
    case idle
    case loading(String)
    case loaded
    case failed(String)
}

/// Shared, app-wide cache of loaded mountain data. Injected through the environment.
@MainActor
@Observable
final class MountainDataStore {
    private static let logger = Logger(subsystem: "com.trek.app", category: "data")
    let catalog: [Mountain]
    private(set) var phases: [String: LoadPhase] = [:]
    private(set) var data: [String: MountainData] = [:]
    private let repository: MountainRepository

    init(repository: MountainRepository, catalog: [Mountain]) {
        self.repository = repository
        self.catalog = catalog
    }

    func mountain(id: String) -> Mountain? {
        catalog.first { $0.id == id }
    }

    func phase(for id: String) -> LoadPhase {
        phases[id] ?? .idle
    }

    func load(_ mountain: Mountain, force: Bool = false) async {
        if !force, data[mountain.id] != nil { return }
        if case .loading = phase(for: mountain.id) { return }
        guard let trailhead = mountain.trailheads.first else {
            phases[mountain.id] = .failed("No trailhead is set for this mountain yet.")
            return
        }
        do {
            phases[mountain.id] = .loading("Finding the trail on OpenStreetMap…")
            let trail = try await repository.loadTrail(for: mountain, from: trailhead)
            phases[mountain.id] = .loading("Getting the mountain weather…")
            var forecast: WeatherForecast?
            do {
                forecast = try await repository.loadForecast(for: mountain)
            } catch {
                // Weather is optional for the screen, but a failure must be visible in the Xcode console.
                Self.logger.error("Weather failed for \(mountain.id, privacy: .public): \(String(describing: error), privacy: .public)")
            }
            data[mountain.id] = MountainData(mountain: mountain, trailhead: trailhead, trail: trail, contours: [], forecast: forecast)
            phases[mountain.id] = .loaded
            // Contours are nice to have: load after the screen is usable.
            let contours = (try? await repository.loadContours(for: trail)) ?? []
            data[mountain.id]?.contours = contours
        } catch {
            phases[mountain.id] = .failed(error.localizedDescription)
        }
    }
}
