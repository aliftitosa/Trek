import Foundation

/// Every screen after the mountain list:
/// Detail → Ready to Hike → Trek map (up) → Summit summary → Trek map (down) → Basecamp summary.
enum Route: Hashable {
    case detail(mountainID: String)
    case prep(mountainID: String)
    case trek(mountainID: String, simulated: Bool, direction: TrekDirection = .ascent)
    case summary(TrekResult)
}
