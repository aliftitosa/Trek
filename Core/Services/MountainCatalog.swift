import Foundation

/// Loads the bundled mountain list (`mountains.json`).
enum MountainCatalog {
    static func load(bundle: Bundle = .main) -> [Mountain] {
        guard let url = bundle.url(forResource: "mountains", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let mountains = try? JSONDecoder().decode([Mountain].self, from: data) else {
            return []
        }
        return mountains
    }
}
