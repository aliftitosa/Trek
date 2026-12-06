import Observation

/// Owns the single navigation path of the app (one linear flow, no tab bar).
@MainActor
@Observable
final class AppRouter {
    var path: [Route] = []

    func push(_ route: Route) {
        path.append(route)
    }

    /// Replaces the last `count` screens with `route`, so Back skips finished steps.
    func replaceLast(_ count: Int, with route: Route) {
        path.removeLast(min(count, path.count))
        path.append(route)
    }

    func popToRoot() {
        path.removeAll()
    }
}
