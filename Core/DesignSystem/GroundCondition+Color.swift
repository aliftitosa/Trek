import SwiftUI

extension GroundCondition {
    var color: Color {
        switch self {
        case .dry: Color("ConditionDry")
        case .wet: Color("ConditionWet")
        case .slippery: Color("ConditionSlippery")
        case .muddy: Color("ConditionMuddy")
        case .loose: Color("ConditionLoose")
        case .hazard: Color("ConditionHazard")
        }
    }

    var symbolName: String {
        switch self {
        case .dry: "sun.max"
        case .wet: "drop"
        case .slippery: "exclamationmark.triangle"
        case .muddy: "drop.fill"
        case .loose: "circle.grid.cross"
        case .hazard: "exclamationmark.octagon"
        }
    }
}
