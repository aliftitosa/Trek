import Foundation

enum TrekDataError: LocalizedError {
    case badResponse(Int)
    case noTrailFound
    case trailheadTooFar(Double)
    case summitTooFar(Double)
    case incompleteElevation

    var errorDescription: String? {
        switch self {
        case .badResponse(let code):
            "The server answered with code \(code). Try again in a moment."
        case .noTrailFound:
            "This route is not connected in OpenStreetMap yet."
        case .trailheadTooFar(let meters):
            "The nearest OpenStreetMap path is \(Int(meters)) m from the trailhead."
        case .summitTooFar(let meters):
            "The nearest OpenStreetMap path is \(Int(meters)) m from the summit."
        case .incompleteElevation:
            "Elevation data is incomplete."
        }
    }
}
