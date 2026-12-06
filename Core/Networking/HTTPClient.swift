import Foundation

/// Fetches data with a disk cache: fresh cache first, then network, then stale cache when offline.
struct HTTPClient: Sendable {
    let cache: ResponseCache

    func data(for request: URLRequest, maxAge: TimeInterval) async throws -> Data {
        let key = cacheKey(for: request)
        if let cached = await cache.load(key: key), Date.now.timeIntervalSince(cached.savedAt) < maxAge {
            return cached.data
        }
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                throw TrekDataError.badResponse(http.statusCode)
            }
            await cache.store(data, key: key)
            return data
        } catch {
            if let cached = await cache.load(key: key) {
                return cached.data
            }
            throw error
        }
    }

    private func cacheKey(for request: URLRequest) -> String {
        let url = request.url?.absoluteString ?? ""
        let body = request.httpBody.map { String(decoding: $0, as: UTF8.self) } ?? ""
        return url + "|" + body
    }
}
