import CoreFoundation
import Foundation

/// Validates the required map ID and V10 appearance fields before projection.
nonisolated struct FPLNavV10DocumentValidator {
    // The shared codec trims appearance names with ECMAScript String.trim().
    private static let appearanceNameWhitespace = CharacterSet(
        charactersIn: "\u{0009}\u{000A}\u{000B}\u{000C}\u{000D}\u{0020}\u{00A0}\u{1680}"
            + "\u{2000}\u{2001}\u{2002}\u{2003}\u{2004}\u{2005}\u{2006}\u{2007}\u{2008}\u{2009}\u{200A}"
            + "\u{2028}\u{2029}\u{202F}\u{205F}\u{3000}\u{FEFF}"
    )

    func validate(_ root: [String: Any]) throws {
        guard let workspace = root["workspace"] as? [String: Any],
              let mapID = workspace["selectedMapId"] as? String,
              !mapID.isEmpty else {
            throw FPLNavDecoderError.invalidV10Document("workspace.selectedMapId must be a nonempty string")
        }

        guard let navigation = root["navigation"] as? [String: Any],
              let presentation = navigation["presentation"] as? [String: Any] else {
            throw FPLNavDecoderError.invalidV10Document("navigation.presentation must be an object")
        }
        for key in ["showMinuteMarks", "showDriftLines"] {
            guard let flag = presentation[key] as? NSNumber,
                  CFGetTypeID(flag) == CFBooleanGetTypeID() else {
                throw FPLNavDecoderError.invalidV10Document("navigation.presentation.\(key) must be a boolean")
            }
        }

        if let value = presentation["appliedAppearanceSet"] {
            try validateAppearanceSet(value)
        }
    }

    private func validateAppearanceSet(_ value: Any) throws {
        let path = "navigation.presentation.appliedAppearanceSet"
        guard let fields = value as? [String: Any], Set(fields.keys) == ["name", "status"] else {
            throw FPLNavDecoderError.invalidV10Document("\(path) must contain only name and status")
        }
        guard let name = fields["name"] as? String,
              (1...80).contains(name.trimmingCharacters(in: Self.appearanceNameWhitespace).unicodeScalars.count) else {
            throw FPLNavDecoderError.invalidV10Document("\(path).name must contain 1–80 Unicode code points after trimming")
        }
        guard let status = fields["status"] as? String, ["applied", "customized"].contains(status) else {
            throw FPLNavDecoderError.invalidV10Document("\(path).status must be applied or customized")
        }
    }
}
