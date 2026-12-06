import Foundation

extension Double {
    /// Fixed-point, locale-independent string for API query parameters.
    var coordinateString: String {
        formatted(.number.precision(.fractionLength(6)).grouping(.never).locale(Locale(identifier: "en_US_POSIX")))
    }
}
