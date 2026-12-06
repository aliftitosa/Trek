import Foundation

/// Display formatting shared by all screens.
enum TrekFormat {
    static func duration(_ seconds: TimeInterval) -> String {
        Duration.seconds(max(0, seconds)).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated, maximumUnitCount: 2))
    }

    static func distance(_ meters: Double) -> String {
        if meters < 1000 {
            return "\(Int((meters / 10).rounded() * 10)) m"
        }
        return "\((meters / 1000).formatted(.number.precision(.fractionLength(1)))) km"
    }

    static func elevation(_ meters: Double) -> String {
        "\(Int(meters.rounded()).formatted()) m"
    }

    static func meters(_ meters: Double) -> String {
        "\(Int(meters.rounded()).formatted()) m"
    }

    static func temperature(_ celsius: Double) -> String {
        "\(Int(celsius.rounded()))°C"
    }

    static func time(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }

    /// Strava-style pace, e.g. "28:15 /km".
    static func pace(_ secondsPerKilometer: TimeInterval) -> String {
        let total = Int(secondsPerKilometer.rounded())
        let seconds = (total % 60).formatted(.number.precision(.integerLength(2)))
        return "\(total / 60):\(seconds) /km"
    }

    static func verticalRate(_ metersPerHour: Double) -> String {
        "\(Int(metersPerHour.rounded()).formatted()) m/h"
    }
}
