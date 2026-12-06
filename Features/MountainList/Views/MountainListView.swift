import SwiftUI

struct MountainListView: View {
    @Environment(MountainDataStore.self) private var store
    @State private var viewModel = MountainListViewModel()

    var body: some View {
        let mountains = viewModel.filtered(store.catalog)
        List(mountains) { mountain in
            NavigationLink(value: Route.detail(mountainID: mountain.id)) {
                MountainRow(mountain: mountain)
            }
            .listRowBackground(TrekColor.card)
        }
        .scrollContentBackground(.hidden)
        .background(MountainBackground())
        .navigationTitle("Mountains")
        .searchable(text: $viewModel.query, prompt: "Search mountains")
        .overlay {
            if mountains.isEmpty {
                ContentUnavailableView.search(text: viewModel.query)
            }
        }
    }
}

struct MountainRow: View {
    let mountain: Mountain

    var body: some View {
        HStack(spacing: 14) {
            TrekLogo()
                .frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(mountain.name).font(.headline)
                Text("\(mountain.region) · \(TrekFormat.elevation(mountain.summitElevation))")
                    .font(.subheadline)
                    .foregroundStyle(TrekColor.textSecondary)
            }
        }
    }
}
