import Foundation

/// Text handed over by the share extension, waiting for the app to act on it.
/// The extension writes the same key in the same app group.
enum ShareInbox {
    static let group = "group.com.anubhav.keepmefit"
    static let key = "sharedInbox"

    private static var defaults: UserDefaults? { UserDefaults(suiteName: group) }

    static var items: [String] {
        defaults?.stringArray(forKey: key) ?? []
    }

    static func remove(_ item: String) {
        defaults?.set(items.filter { $0 != item }, forKey: key)
    }
}
