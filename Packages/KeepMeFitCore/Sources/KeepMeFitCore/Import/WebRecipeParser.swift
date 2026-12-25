import Foundation

/// Reads a recipe from a web page's schema.org data, which most recipe sites
/// publish. Pages without it (video posts, for example) still give a title.
public enum WebRecipeParser {
    public static func recipe(html: String, url: URL) -> RecipeDraft {
        let node = jsonBlocks(in: html).lazy.compactMap(findRecipe).first
        var draft = RecipeDraft(title: "")
        if LinkClassifier.isVideo(url) { draft.videoURL = url } else { draft.sourceURL = url }

        if let node {
            draft.title = text(node["name"])
            draft.summary = text(node["description"])
            draft.ingredients = strings(node["recipeIngredient"] ?? node["ingredients"])
                .map { RecipeLine(clean($0)) }.filter { !$0.text.isEmpty }
            draft.steps = steps(node["recipeInstructions"])
            let yield = strings(node["recipeYield"]).max { $0.count < $1.count }
            draft.servingsNote = yield.map(clean) ?? ""
            draft.servings = ServingsParser.servings(from: yield)
            draft.prepMinutes = minutes(node["prepTime"])
            draft.cookMinutes = minutes(node["cookTime"])
            draft.totalMinutes = minutes(node["totalTime"])
            if let facts = node["nutrition"] as? [String: Any] {
                draft.nutrition = Nutrition(
                    calories: number(facts["calories"]), protein: number(facts["proteinContent"]),
                    carbs: number(facts["carbohydrateContent"]), fat: number(facts["fatContent"]),
                    fiber: number(facts["fiberContent"]))
            }
            if draft.videoURL == nil, let video = node["video"] as? [String: Any] {
                draft.videoURL = LinkClassifier.webURL(text(video["contentUrl"] ?? video["embedUrl"]))
            }
        }
        if draft.title.isEmpty {
            draft.title = metaTitle(in: html) ?? url.host() ?? "Saved link"
        }
        draft.importID = url.absoluteString
        draft.tags = RecipeTagger().suggestTags(for: draft)
        return draft
    }

    /// The address of the recipe's picture, for the app to download.
    public static func imageURL(html: String) -> URL? {
        guard let node = jsonBlocks(in: html).lazy.compactMap(findRecipe).first else { return nil }
        func first(_ value: Any?) -> String? {
            if let string = value as? String { return string }
            if let list = value as? [Any] { return list.lazy.compactMap(first).first }
            return (value as? [String: Any])?["url"] as? String
        }
        return first(node["image"]).flatMap(LinkClassifier.webURL)
    }

    // MARK: Page

    private static func jsonBlocks(in html: String) -> [Any] {
        var blocks: [Any] = []
        var rest = Substring(html)
        while let open = rest.range(of: "<script", options: .caseInsensitive),
              let tagEnd = rest[open.upperBound...].firstIndex(of: ">"),
              let close = rest[tagEnd...].range(of: "</script", options: .caseInsensitive) {
            let attributes = rest[open.upperBound..<tagEnd].lowercased()
            if attributes.contains("ld+json") {
                let body = rest[rest.index(after: tagEnd)..<close.lowerBound]
                // Some sites leave raw line breaks inside strings, which JSON forbids.
                let cleaned = body.replacingOccurrences(of: "\r", with: " ")
                    .replacingOccurrences(of: "\n", with: " ")
                    .replacingOccurrences(of: "\t", with: " ")
                if let value = try? JSONSerialization.jsonObject(with: Data(cleaned.utf8)) {
                    blocks.append(value)
                }
            }
            rest = rest[close.upperBound...]
        }
        return blocks
    }

    private static func findRecipe(_ value: Any) -> [String: Any]? {
        if let list = value as? [Any] { return list.lazy.compactMap(findRecipe).first }
        guard let object = value as? [String: Any] else { return nil }
        if strings(object["@type"]).contains("Recipe") { return object }
        return object["@graph"].flatMap(findRecipe)
    }

    private static func metaTitle(in html: String) -> String? {
        let patterns = [#"<meta[^>]+property=["']og:title["'][^>]+content=["']([^"']*)["']"#,
                        #"<title[^>]*>([^<]*)</title>"#]
        for pattern in patterns {
            guard let expression = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
                  let match = expression.firstMatch(in: html, range: NSRange(html.startIndex..., in: html)),
                  let range = Range(match.range(at: 1), in: html) else { continue }
            let title = clean(String(html[range]))
            if !title.isEmpty { return title }
        }
        return nil
    }

    // MARK: Values

    private static func strings(_ value: Any?) -> [String] {
        if let string = value as? String { return [string] }
        if let number = value as? NSNumber { return [number.stringValue] }
        return (value as? [Any])?.flatMap(strings) ?? []
    }

    private static func text(_ value: Any?) -> String {
        clean(strings(value).first ?? "")
    }

    private static func steps(_ value: Any?) -> [RecipeLine] {
        if let string = value as? String {
            let broken = string.replacingOccurrences(of: #"</(p|li)>|<br\s*/?>"#, with: "\n",
                                                     options: .regularExpression)
            return broken.split(whereSeparator: \.isNewline)
                .map { RecipeLine(clean(String($0))) }.filter { !$0.text.isEmpty }
        }
        if let list = value as? [Any] { return list.flatMap(steps) }
        guard let object = value as? [String: Any] else { return [] }
        if let children = object["itemListElement"] {
            let heading = text(object["name"])
            return (heading.isEmpty ? [] : [RecipeLine(heading, isHeading: true)]) + steps(children)
        }
        let step = text(object["text"] ?? object["name"])
        return step.isEmpty ? [] : [RecipeLine(step)]
    }

    /// Removes markup and the common character references.
    static func clean(_ text: String) -> String {
        var result = text.replacingOccurrences(of: #"<[^>]+>"#, with: " ", options: .regularExpression)
        for (entity, character) in [("&nbsp;", " "), ("&quot;", "\""), ("&#39;", "'"), ("&#039;", "'"),
                                    ("&#x27;", "'"), ("&#8217;", "’"), ("&#8211;", "–"), ("&#189;", "½"),
                                    ("&frac12;", "½"), ("&lt;", "<"), ("&gt;", ">"), ("&amp;", "&")] {
            result = result.replacingOccurrences(of: entity, with: character)
        }
        return result.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// ISO 8601 durations such as `PT1H30M`.
    private static func minutes(_ value: Any?) -> Int? {
        guard let text = value as? String,
              let match = text.uppercased().wholeMatch(of: /P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:\d+S)?)?/)
        else { return nil }
        let total = (match.1.flatMap { Int($0) } ?? 0) * 1_440
            + (match.2.flatMap { Int($0) } ?? 0) * 60
            + (match.3.flatMap { Int($0) } ?? 0)
        return total > 0 ? total : nil
    }

    private static func number(_ value: Any?) -> Double? {
        guard let text = strings(value).first?.replacingOccurrences(of: ",", with: ""),
              let match = text.firstMatch(of: /\d+(?:\.\d+)?/) else { return nil }
        return Double(match.0)
    }
}
