import Foundation

extension Array {
    /// Element at `index`, or nil when out of bounds.
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
