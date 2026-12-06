import CryptoKit
import Foundation

/// Stores raw API responses on disk so the trail, terrain and last forecast work offline.
actor ResponseCache {
    private let directory: URL

    init(name: String = "TrekCache") {
        directory = URL.cachesDirectory.appending(path: name)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    func load(key: String) -> (data: Data, savedAt: Date)? {
        let url = fileURL(for: key)
        guard let data = try? Data(contentsOf: url) else { return nil }
        let attributes = try? FileManager.default.attributesOfItem(atPath: url.path(percentEncoded: false))
        let savedAt = attributes?[.modificationDate] as? Date ?? .distantPast
        return (data, savedAt)
    }

    func store(_ data: Data, key: String) {
        try? data.write(to: fileURL(for: key), options: .atomic)
    }

    private func fileURL(for key: String) -> URL {
        let digest = SHA256.hash(data: Data(key.utf8))
        let name = digest.map { byte in
            let hex = String(byte, radix: 16)
            return hex.count == 1 ? "0" + hex : hex
        }.joined()
        return directory.appending(path: name)
    }
}
