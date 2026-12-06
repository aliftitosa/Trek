import Foundation
import Observation

/// The hiker's personal pace factor (1.0 = Tobler standard), learned from finished hikes.
@MainActor
@Observable
final class PaceStore {
    private(set) var factor: Double
    private(set) var isCalibrated: Bool
    private let defaults: UserDefaults
    private static let key = "personalPaceFactor"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let stored = defaults.double(forKey: Self.key)
        isCalibrated = stored > 0
        factor = stored > 0 ? stored : 1.0
    }

    func record(_ newFactor: Double) {
        factor = min(max(newFactor, 0.4), 1.6)
        isCalibrated = true
        defaults.set(factor, forKey: Self.key)
    }
}
