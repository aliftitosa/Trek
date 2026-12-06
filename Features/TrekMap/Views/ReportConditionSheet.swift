import SwiftData
import SwiftUI

struct ReportConditionSheet: View {
    let viewModel: TrekMapViewModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(GroundCondition.allCases) { condition in
                        Button {
                            viewModel.report(condition, in: modelContext)
                            dismiss()
                        } label: {
                            Label {
                                Text(condition.label).foregroundStyle(Color.primary)
                            } icon: {
                                Image(systemName: condition.symbolName).foregroundStyle(condition.color)
                            }
                        }
                    }
                } footer: {
                    Text("Saved on this device. It replaces the weather estimate within 200 m for the next 6 hours.")
                }
            }
            .navigationTitle("Ground here?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
