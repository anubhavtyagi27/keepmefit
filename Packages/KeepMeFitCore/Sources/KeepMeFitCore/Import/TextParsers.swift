import Foundation

public enum DurationParser {
    /// Reads values such as `15min`, `1h`, `8h 20min` or `45` as minutes.
    public static func minutes(from text: String?) -> Int? {
        guard let text = text?.lowercased(), !text.isEmpty else { return nil }
        var total = 0
        var matched = false
        for match in text.matches(of: /(\d+)\s*(h|hr|hrs|hour|hours|m|min|mins|minute|minutes)\b/) {
            guard let value = Int(match.1) else { continue }
            total += match.2.hasPrefix("h") ? value * 60 : value
            matched = true
        }
        if matched { return total }
        return Int(text.trimmingCharacters(in: .whitespaces))
    }
}

public enum ServingsParser {
    /// The first number in text such as `4 to 6 servings` or `Serves 4`.
    /// Returns `nil` for yields counted in pieces ("12 eggs", "13 cutlets").
    public static func servings(from text: String?) -> Int? {
        guard let text = text?.lowercased(),
              let match = text.firstMatch(of: /\d+/),
              let value = Int(match.0), value > 0 else { return nil }
        let pieces = ["egg", "cutlet", "pancake", "piece", "cup"]
        return pieces.contains(where: text.contains) ? nil : value
    }
}

public enum NutritionParser {
    private enum Field: CaseIterable {
        case calories, protein, carbs, fat, fiber

        var names: [String] {
            switch self {
            case .calories: ["calories", "cal", "kcal"]
            case .protein: ["protein"]
            case .carbs: ["carbohydrates", "carbs"]
            case .fat: ["fat", "total fat"]
            case .fiber: ["fiber", "fibre"]
            }
        }
    }

    /// Reads one value per line, written either as `Protein 41.8 grams`
    /// (with optional bold markers) or as `37g protein`.
    public static func nutrition(from text: String?) -> Nutrition {
        var result = Nutrition()
        guard let text else { return result }
        for rawLine in text.split(whereSeparator: \.isNewline) {
            let line = rawLine.lowercased()
                .replacingOccurrences(of: "*", with: "")
                .replacingOccurrences(of: ",", with: "")
                .trimmingCharacters(in: .whitespaces)
            guard let parsed = split(line),
                  let field = Field.allCases.first(where: { $0.names.contains(parsed.name) })
            else { continue }
            switch field {
            case .calories: result.calories = parsed.value
            case .protein: result.protein = parsed.value
            case .carbs: result.carbs = parsed.value
            case .fat: result.fat = parsed.value
            case .fiber: result.fiber = parsed.value
            }
        }
        return result
    }

    private static func split(_ line: String) -> (name: String, value: Double)? {
        // "Saturated fat 8 g" keeps its full name, so it never counts as "fat".
        if let match = line.wholeMatch(of: /([a-z ]+?):?\s+(\d+(?:\.\d+)?)\s*[a-z]*/),
           let value = Double(match.2) {
            return (String(match.1), value)
        }
        if let match = line.wholeMatch(of: /(\d+(?:\.\d+)?)\s*(?:g|mg|kcal)?\s+([a-z ]+)/),
           let value = Double(match.1) {
            return (String(match.2), value)
        }
        return nil
    }
}

public enum LinkClassifier {
    private static let videoHosts = ["youtube.com", "youtu.be", "instagram.com", "tiktok.com", "vimeo.com"]

    public static func isVideo(_ url: URL) -> Bool {
        guard let host = url.host()?.lowercased() else { return false }
        return videoHosts.contains { host == $0 || host.hasSuffix("." + $0) }
    }

    /// A web address, or `nil` for anything else.
    public static func webURL(_ text: String) -> URL? {
        guard let url = URL(string: text.trimmingCharacters(in: .whitespacesAndNewlines)),
              let scheme = url.scheme?.lowercased(), ["http", "https"].contains(scheme),
              url.host() != nil else { return nil }
        return url
    }
}
