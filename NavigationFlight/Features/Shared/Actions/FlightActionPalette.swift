import SwiftUI

enum FlightActionPalette {
    /// Approved review supporting text on light content surfaces; retain the
    /// system's adaptive secondary label in dark appearance.
    static let supportingText = Color(uiColor: UIColor { traits in
        if traits.userInterfaceStyle == .dark {
            return UIColor.secondaryLabel.resolvedColor(with: traits)
        }
        return UIColor(red: 82 / 255, green: 82 / 255, blue: 89 / 255, alpha: 1)
    })
}
