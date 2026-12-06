import Foundation
import SwiftData

/// A ground-condition report stored on this device (no server yet).
@Model
final class ConditionReport {
    var mountainID: String = ""
    var distanceAlongTrail: Double = 0
    var conditionRaw: String = GroundCondition.dry.rawValue
    var createdAt: Date = Date.now

    init(mountainID: String, distanceAlongTrail: Double, condition: GroundCondition, createdAt: Date = .now) {
        self.mountainID = mountainID
        self.distanceAlongTrail = distanceAlongTrail
        self.conditionRaw = condition.rawValue
        self.createdAt = createdAt
    }

    var condition: GroundCondition {
        GroundCondition(rawValue: conditionRaw) ?? .dry
    }

    var snapshot: ReportSnapshot {
        ReportSnapshot(distance: distanceAlongTrail, condition: condition, createdAt: createdAt)
    }
}
