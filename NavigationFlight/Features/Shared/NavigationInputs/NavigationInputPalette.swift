import SwiftUI

/// Approved editor text tokens, resolved against opaque system panel surfaces.
enum NavigationInputPalette {
    static let secondary = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? .secondaryLabel
            : UIColor(red: 102 / 255, green: 105 / 255, blue: 112 / 255, alpha: 1)
    })
    static let error = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? .systemOrange
            : UIColor(red: 189 / 255, green: 51 / 255, blue: 20 / 255, alpha: 1)
    })
}
