import UIKit
import UniformTypeIdentifiers

/// Takes a link from the share sheet and leaves it for the app. The extension
/// does no work of its own, so it stays quick.
final class ShareViewController: UIViewController {
    // Keep in step with ShareInbox in the app.
    private let group = "group.com.anubhav.keepmefit"
    private let key = "sharedInbox"

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .headline)
        label.numberOfLines = 0
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            label.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            label.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor)
        ])

        Task {
            if let text = await sharedText(), let defaults = UserDefaults(suiteName: group) {
                var items = defaults.stringArray(forKey: key) ?? []
                if !items.contains(text) { items.append(text) }
                defaults.set(items, forKey: key)
                label.text = "Saved. Open KeepMeFit to finish."
            } else {
                label.text = "There is no link here to save."
            }
            try? await Task.sleep(for: .seconds(1.2))
            extensionContext?.completeRequest(returningItems: nil)
        }
    }

    /// A shared web address if there is one, otherwise shared text.
    private func sharedText() async -> String? {
        let providers = (extensionContext?.inputItems as? [NSExtensionItem] ?? [])
            .flatMap { $0.attachments ?? [] }
        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
            if let url = try? await provider.loadItem(forTypeIdentifier: UTType.url.identifier) as? URL {
                return url.absoluteString
            }
        }
        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
            if let text = try? await provider.loadItem(forTypeIdentifier: UTType.plainText.identifier) as? String {
                return text
            }
        }
        return nil
    }
}
