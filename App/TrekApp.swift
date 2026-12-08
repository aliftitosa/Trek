import SwiftData
import SwiftUI

@main
struct TrekApp: App {
    @State private var store = MountainDataStore(repository: .live(), catalog: MountainCatalog.load())
    @State private var router = AppRouter()
    @State private var pace = PaceStore()
    @State private var offlineMaps = OfflineMapStore()

    init() {
        // Must run before any Mapbox map is created.
        MapboxSetup.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(router)
                .environment(pace)
                .environment(offlineMaps)
                .tint(TrekColor.accent)
        }
        .modelContainer(for: ConditionReport.self)
    }
}
