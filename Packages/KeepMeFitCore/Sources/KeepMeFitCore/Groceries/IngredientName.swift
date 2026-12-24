import Foundation

/// Reduces an ingredient line such as "2 tbsp Greek yogurt, whisked" to the
/// thing you would buy ("yogurt"). It is a word-list heuristic, so the app lets
/// the person correct the pantry rather than trusting it for quantities.
public enum IngredientName {
    private static let units: Set<String> = [
        "g", "gm", "gms", "gram", "grams", "kg", "mg", "ml", "l", "litre", "liter", "oz", "ounce", "ounces",
        "lb", "lbs", "pound", "pounds", "cup", "cups", "tbsp", "tbspn", "tablespoon", "tablespoons", "tsp",
        "teaspoon", "teaspoons", "inch", "inches", "cm", "piece", "pieces", "clove", "cloves", "pinch",
        "handful", "bunch", "sprig", "sprigs", "slice", "slices", "can", "cans", "pack", "packet", "stalk",
        "stalks", "tspn", "tbs", "चम्मच", "कप", "डेढ़", "आधा", "छोटा", "बड़ा", "बड़े", "मध्यम", "स्वादानुसार",
        "थोड़ी", "सी", "small", "medium", "large", "big", "whole", "half", "a", "an", "of", "few", "heaped"
    ]

    private static let descriptions: Set<String> = [
        "fresh", "freshly", "dried", "dry", "chopped", "finely", "roughly", "thinly", "sliced", "diced",
        "minced", "grated", "crushed", "ground", "peeled", "deseeded", "slit", "boiled", "cooked", "soaked",
        "toasted", "roasted", "melted", "softened", "beaten", "lightly", "cubed", "shredded", "torn",
        "rinsed", "drained", "unsalted", "salted", "boneless", "skinless", "extra", "virgin", "extra-virgin",
        "organic", "raw", "ripe", "frozen", "thawed", "optional", "uncooked", "natural", "neutral", "baby",
        "about", "approximately", "plus", "more", "or", "to"
    ]

    /// Longest phrases first, so "gram flour" wins over "gram".
    private static let synonyms: [(String, String)] = [
        ("black-eyed pea", "lobhia"), ("gram flour", "besan"), ("hung curd", "yogurt"),
        ("greek yogurt", "yogurt"), ("plain yogurt", "yogurt"), ("curd", "yogurt"), ("dahi", "yogurt"),
        ("cilantro", "coriander leaves"), ("dhania", "coriander"), ("jeera", "cumin"), ("haldi", "turmeric"),
        ("scallion", "spring onion"), ("green onion", "spring onion"), ("bell pepper", "capsicum"),
        ("green chilli", "green chilli"), ("green chili", "green chilli"), ("green chilie", "green chilli"),
        ("kasuri methi", "kasuri methi"), ("corn flour", "cornflour"), ("garbanzo", "chickpea")
    ]

    /// Things assumed to be in any kitchen, which never go on a shopping list.
    public static let staples: Set<String> = [
        "water", "hot water", "cold water", "salt", "sea salt", "kosher salt", "fine salt", "black pepper",
        "salt black pepper", "sea salt black pepper", "salt pepper", "oil"
    ]

    /// `nil` for headings and lines with no recognisable item.
    public static func key(for line: String) -> String? {
        // Drop asides. The item is in the first comma-separated part that names
        // one: "boneless, skinless chicken" puts only an adjective first.
        line.lowercased()
            .replacing(/\([^()]*(\([^()]*\))?[^()]*\)/, with: " ")
            .split(whereSeparator: { $0 == "," || $0 == ";" })
            .lazy.compactMap { key(forPart: String($0)) }
            .first
    }

    private static func key(forPart part: String) -> String? {
        var text = part
        for separator in [" - ", " – ", " for ", " to taste", " as required", " as needed"] {
            if let range = text.range(of: separator) { text = String(text[..<range.lowerBound]) }
        }
        if let range = text.range(of: "juice of ") {
            text = text[range.upperBound...] + " juice"
        }
        var words = text
            .split { !($0.isLetter || $0 == "-" || $0.unicodeScalars.allSatisfy { $0.properties.generalCategory == .nonspacingMark }) }
            .map(String.init)
        words.removeAll { units.contains($0) || descriptions.contains($0) || $0 == "-" }
        while words.first == "and" { words.removeFirst() }
        while words.last == "and" { words.removeLast() }
        words.removeAll { $0 == "and" }
        // "For the dressing" and "Ingredients" are headings typed as lines.
        guard let first = words.first, first != "for", words != ["ingredients"] else { return nil }
        words[words.count - 1] = singular(words[words.count - 1])
        var name = words.joined(separator: " ")
        for (phrase, replacement) in synonyms where (" " + name + " ").contains(" \(phrase) ") {
            name = (" " + name + " ").replacingOccurrences(of: " \(phrase) ", with: " \(replacement) ")
                .trimmingCharacters(in: .whitespaces)
            break
        }
        // "cilantro leaves" becomes "coriander leaves leaves".
        return name.replacingOccurrences(of: "leaves leaves", with: "leaves")
    }

    public static func keys(for lines: [RecipeLine]) -> Set<String> {
        Set(lines.filter { !$0.isHeading }.compactMap { key(for: $0.text) })
    }

    private static func singular(_ word: String) -> String {
        guard word.count > 3, word.allSatisfy(\.isASCII) else { return word }
        if ["chillies", "chilies", "chillis", "chilis"].contains(word) { return "chilli" }
        if word == "leaves" { return word }
        if word.hasSuffix("ies") { return String(word.dropLast(3)) + "y" }
        if word.hasSuffix("shes") || word.hasSuffix("ches") || word.hasSuffix("oes") { return String(word.dropLast(2)) }
        if word.hasSuffix("ss") || word.hasSuffix("us") || word.hasSuffix("hummus") { return word }
        if word.hasSuffix("s") { return String(word.dropLast()) }
        return word
    }
}
