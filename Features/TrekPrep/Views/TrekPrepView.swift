import SwiftUI

struct TrekPrepView: View {
    let data: MountainData
    @Environment(PaceStore.self) private var pace
    @State private var viewModel: TrekPrepViewModel?

    var body: some View {
        Group {
            if let viewModel {
                PrepContent(viewModel: viewModel)
            } else {
                ProgressView()
            }
        }
        .background(MountainBackground())
        .navigationTitle("Ready to Hike")
        .task {
            if viewModel == nil {
                viewModel = TrekPrepViewModel(data: data, pace: pace)
            }
        }
    }
}

struct PrepContent: View {
    @Bindable var viewModel: TrekPrepViewModel
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    DatePicker("Start time", selection: $viewModel.departure, displayedComponents: .hourAndMinute)
                        .font(.headline)
                    Divider()
                    ForEach(viewModel.stops) { stop in
                        HStack(spacing: 12) {
                            Text(TrekFormat.time(stop.time))
                                .font(.subheadline.bold())
                                .monospacedDigit()
                                .frame(width: 56, alignment: .leading)
                            Label(stop.title, systemImage: stop.systemImage)
                                .foregroundStyle(stop.isWarning ? TrekColor.warning : Color.primary)
                        }
                    }
                }
                .trekCard()

                Text("Trail briefing")
                    .font(.title3.bold())
                    .padding(.top, 4)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(viewModel.briefing) { item in
                        BriefingTile(item: item)
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    ShareLink(item: viewModel.planText) {
                        Label("Share plan with family", systemImage: "square.and.arrow.up")
                    }
                    Divider()
                    ForEach(viewModel.data.mountain.contacts) { contact in
                        if let url = URL(string: "tel:\(contact.phone)") {
                            Link(destination: url) {
                                LabeledContent {
                                    Text(contact.phone).monospacedDigit()
                                } label: {
                                    Label(contact.name, systemImage: "phone.fill")
                                }
                            }
                        }
                    }
                }
                .trekCard()

                #if DEBUG
                Toggle("Simulate hike (move the hiker yourself)", isOn: $viewModel.simulate)
                    .trekCard()
                #endif
            }
            .padding()
        }
        .safeAreaInset(edge: .bottom) {
            Button("Start Trek") {
                router.push(.trek(mountainID: viewModel.data.mountain.id, simulated: viewModel.simulate))
            }
            .buttonStyle(.trekPrimary)
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
    }
}

struct BriefingTile: View {
    let item: TrekPrepViewModel.BriefingItem

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(item.title, systemImage: item.systemImage)
                .font(.caption.bold())
                .foregroundStyle(TrekColor.accent)
            Text(item.value)
                .font(.title3.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(item.detail)
                .font(.caption)
                .foregroundStyle(TrekColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
        .padding(14)
        .background(TrekColor.card, in: .rect(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }
}
