import Foundation

struct EmergencyContact: Codable, Hashable, Identifiable, Sendable {
    let name: String
    let phone: String

    var id: String { phone }
}
