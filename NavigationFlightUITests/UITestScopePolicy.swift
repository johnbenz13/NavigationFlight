import Foundation

/// Pure policy shared by worker setup and every app launch/relaunch.
enum UITestScopePolicy {
    static let defaultCategory = "UICTContentSizeCategoryL"
    static let categoryArgument = "-UIPreferredContentSizeCategoryName"

    static func permitsDeferred(scope: String?, authorization: String?) -> Bool {
        guard scope == "deferred", let authorization else { return false }
        let value = authorization.trimmingCharacters(in: .whitespacesAndNewlines)
        return !value.isEmpty && !value.contains("$(")
    }

    static func launchArguments(_ arguments: [String], permitsDeferred: Bool) throws -> [String] {
        var result: [String] = []
        var categories: [String] = []
        var index = 0
        while index < arguments.count {
            let argument = arguments[index]
            if argument == categoryArgument {
                guard index + 1 < arguments.count else { throw PolicyError.missingCategory }
                categories.append(arguments[index + 1])
                index += 2
            } else if argument.hasPrefix(categoryArgument + "=") {
                categories.append(String(argument.dropFirst(categoryArgument.count + 1)))
                index += 1
            } else {
                result.append(argument)
                index += 1
            }
        }
        // Inspect every override, even when a later argument would replace it.
        guard permitsDeferred || categories.allSatisfy({ $0 == defaultCategory }) else {
            throw PolicyError.unauthorizedCategory
        }
        result += [categoryArgument, categories.last ?? defaultCategory]
        return result
    }

    enum PolicyError: Error {
        case missingCategory
        case unauthorizedCategory
    }
}
