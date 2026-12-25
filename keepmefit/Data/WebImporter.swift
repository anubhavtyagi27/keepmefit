import Foundation
import KeepMeFitCore

/// Downloads a shared recipe page. If that fails, the link is still saved.
struct WebImporter {
    private static let maximumPageBytes = 5_000_000
    private static let maximumImageBytes = 15_000_000

    func recipe(from url: URL) async -> RecipeDraft {
        let page = await download(url, limit: Self.maximumPageBytes)
        let html = page.map { String(decoding: $0, as: UTF8.self) } ?? ""
        var draft = WebRecipeParser.recipe(html: html, url: url)
        if let imageURL = WebRecipeParser.imageURL(html: html),
           let image = await download(imageURL, limit: Self.maximumImageBytes) {
            draft.photos = [image]
        }
        return draft
    }

    private func download(_ url: URL, limit: Int) async -> Data? {
        var request = URLRequest(url: url, timeoutInterval: 20)
        // Without cookies or a referrer, the site learns nothing but the address asked for.
        request.httpShouldHandleCookies = false
        let session = URLSession(configuration: .ephemeral)
        defer { session.finishTasksAndInvalidate() }
        do {
            let (bytes, response) = try await session.bytes(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  response.expectedContentLength <= Int64(limit) else { return nil }
            var data = Data()
            for try await byte in bytes {
                data.append(byte)
                if data.count > limit { return nil }
            }
            return data
        } catch {
            return nil
        }
    }
}
