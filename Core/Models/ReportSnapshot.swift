import Foundation

/// A Sendable copy of a `ConditionReport`, safe to pass into pure logic.
struct ReportSnapshot: Hashable, Sendable {
    let distance: Double
    let condition: GroundCondition
    let createdAt: Date
}
