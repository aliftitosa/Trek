import Foundation

protocol LocationProviding: Sendable {
    func updates() -> AsyncStream<LocationSample>
}
