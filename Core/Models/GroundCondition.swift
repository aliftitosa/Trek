import Foundation

/// Ground condition on a stretch of trail. `paceFactor` slows the time estimate there.
/// The factors are starting assumptions and should be calibrated with recorded hikes.
enum GroundCondition: String, CaseIterable, Codable, Identifiable, Sendable {
    case dry
    case wet
    case slippery
    case muddy
    case loose
    case hazard

    var id: String { rawValue }

    var label: String {
        switch self {
        case .dry: "Dry"
        case .wet: "Wet"
        case .slippery: "Slippery"
        case .muddy: "Muddy"
        case .loose: "Loose gravel"
        case .hazard: "Hazard"
        }
    }

    var paceFactor: Double {
        switch self {
        case .dry: 1.0
        case .wet: 0.85
        case .slippery: 0.7
        case .muddy: 0.7
        case .loose: 0.8
        case .hazard: 0.75
        }
    }

    /// Higher is worse, used to pick the headline condition of a trail.
    var severity: Int {
        switch self {
        case .dry: 0
        case .loose: 1
        case .wet: 2
        case .muddy: 3
        case .slippery: 4
        case .hazard: 5
        }
    }
}
