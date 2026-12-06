import SwiftUI

/// Trek palette. Every color is an asset with a light and a dark variant,
/// checked for WCAG AA: text ≥ 4.5:1 and graphics ≥ 3:1 on cards and backgrounds.
enum TrekColor {
    /// Text, icons and tint (same as the app's AccentColor).
    static let accent = Color("AccentColor")
    static let buttonFill = Color("TrekButtonFill")
    static let buttonLabel = Color("TrekButtonLabel")
    static let card = Color("TrekCard")
    static let textSecondary = Color("TrekTextSecondary")
    static let skyTop = Color("TrekSkyTop")
    static let skyMid = Color("TrekSkyMid")
    static let meadow = Color("TrekMeadow")
    static let ridgeFar = Color("TrekRidgeFar")
    static let ridgeNear = Color("TrekRidgeNear")
    static let profileFill = Color("TrekProfileFill")
    static let contour = Color("TrekContour")
    static let casing = Color("TrekCasing")
    /// Orange summit / "you" marker. Graphic use only.
    static let summit = Color("TrekSummit")
    /// Text color for warnings (rain, off trail).
    static let warning = Color("TrekWarning")
    static let unknown = Color("ConditionUnknown")
    /// Fixed brand colors for the logo (looks the same in both modes).
    static let logoTop = Color(red: 46 / 255, green: 107 / 255, blue: 76 / 255)
    static let logoBottom = Color(red: 18 / 255, green: 48 / 255, blue: 31 / 255)
    static let logoDot = Color(red: 1, green: 138 / 255, blue: 31 / 255)
}
