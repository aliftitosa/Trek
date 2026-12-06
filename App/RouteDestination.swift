import SwiftUI

/// Maps a `Route` to its screen. Screens after Detail need loaded data.
struct RouteDestination: View {
    let route: Route
    @Environment(MountainDataStore.self) private var store

    var body: some View {
        switch route {
        case .detail(let id):
            if let mountain = store.mountain(id: id) {
                MountainDetailView(mountain: mountain)
            } else {
                MissingDataView()
            }
        case .prep(let id):
            if let data = store.data[id] {
                TrekPrepView(data: data)
            } else {
                MissingDataView()
            }
        case .trek(let id, let simulated, let direction):
            if let data = store.data[id] {
                TrekMapView(data: data, simulated: simulated, direction: direction)
                    // New identity per leg, so the descent never reuses the finished climb's state.
                    .id("\(id)-\(direction.rawValue)")
            } else {
                MissingDataView()
            }
        case .summary(let result):
            TrekSummaryView(result: result)
        }
    }
}

struct MissingDataView: View {
    var body: some View {
        ContentUnavailableView("Trail data not loaded", systemImage: "map", description: Text("Go back to the mountain and try again."))
    }
}
