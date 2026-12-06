import SwiftData
import SwiftUI

@main
struct TrekApp: App {
    @State private var store = MountainDataStore(repository: .live(), catalog: MountainCatalog.load())
    @State private var router = AppRouter()
    @State private var pace = PaceStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(router)
                .environment(pace)
                .tint(TrekColor.accent)
        }
        .modelContainer(for: ConditionReport.self)
    }
}
