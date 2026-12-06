import Foundation
import Observation

@MainActor
@Observable
final class MountainListViewModel {
    var query = ""

    func filtered(_ mountains: [Mountain]) -> [Mountain] {
        guard !query.isEmpty else { return mountains }
        return mountains.filter {
            $0.name.localizedStandardContains(query) || $0.region.localizedStandardContains(query)
        }
    }
}
