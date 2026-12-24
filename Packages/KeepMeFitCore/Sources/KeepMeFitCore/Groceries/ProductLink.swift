import Foundation

public enum Store: String, Codable, CaseIterable, Sendable {
    case instamart, zepto, blinkit, other

    public var name: String {
        switch self {
        case .instamart: "Swiggy Instamart"
        case .zepto: "Zepto"
        case .blinkit: "Blinkit"
        case .other: "Other shop"
        }
    }
}

/// A product link shared from a shop. Only the address is read; nothing is fetched.
public struct ProductLink: Equatable, Sendable {
    public var url: URL
    public var store: Store
    /// A guess at the product name from the address, which may be empty.
    public var suggestedName: String

    /// Finds the first web link in shared text, which often has words around it.
    public init?(sharedText: String) {
        guard let url = sharedText.split(whereSeparator: \.isWhitespace)
            .lazy.compactMap({ LinkClassifier.webURL(String($0)) }).first,
            let host = url.host()?.lowercased() else { return nil }
        self.url = url
        func isOn(_ domain: String) -> Bool { host == domain || host.hasSuffix("." + domain) }
        if isOn("swiggy.com") {
            store = .instamart
        } else if isOn("zepto.com") || isOn("zeptonow.com") || isOn("zepto.co.in") {
            store = .zepto
        } else if isOn("blinkit.com") {
            store = .blinkit
        } else {
            store = .other
        }
        // Product paths usually hold a hyphenated name between identifiers.
        let slug = url.pathComponents
            .filter { $0.contains("-") && $0.filter(\.isLetter).count > $0.filter(\.isNumber).count }
            .max { $0.count < $1.count } ?? ""
        suggestedName = slug.split(separator: "-").map { $0.capitalized }.joined(separator: " ")
    }
}
