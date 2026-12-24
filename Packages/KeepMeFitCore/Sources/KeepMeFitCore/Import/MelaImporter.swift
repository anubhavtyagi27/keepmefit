import Foundation
import ZIPFoundation

/// The JSON inside a `.melarecipe` file. Every field except the title is optional.
struct MelaRecipe: Decodable {
    var id: String?
    var title: String
    var text: String?
    var images: [String]?
    var categories: [String]?
    var yield: String?
    var prepTime: String?
    var cookTime: String?
    var totalTime: String?
    var ingredients: String?
    var instructions: String?
    var notes: String?
    var nutrition: String?
    var link: String?
    var favorite: Bool?
    /// Seconds since 2001-01-01, Apple's reference date.
    var date: Double?
}

public struct MelaImportResult: Sendable {
    public var recipes: [RecipeDraft] = []
    /// Names of archive entries or files that could not be read.
    public var failures: [String] = []
}

public enum MelaImportError: Error, LocalizedError, Equatable {
    case unsupportedFile(String)
    case tooLarge(String)

    public var errorDescription: String? {
        switch self {
        case .unsupportedFile(let name): "\(name) is not a .melarecipe or .melarecipes file."
        case .tooLarge(let name): "\(name) is too large to import."
        }
    }
}

public struct MelaImporter: Sendable {
    /// Caps what one archive entry may expand to, so a crafted file cannot exhaust memory.
    static let maximumEntryBytes: UInt64 = 50_000_000
    static let maximumArchiveBytes: UInt64 = 500_000_000

    public init() {}

    public func importFile(at url: URL) throws -> MelaImportResult {
        switch url.pathExtension.lowercased() {
        case "melarecipe":
            var result = MelaImportResult()
            append(try Data(contentsOf: url), named: url.lastPathComponent, to: &result)
            return result
        case "melarecipes":
            return try importArchive(at: url)
        default:
            throw MelaImportError.unsupportedFile(url.lastPathComponent)
        }
    }

    private func importArchive(at url: URL) throws -> MelaImportResult {
        let archive = try Archive(url: url, accessMode: .read)
        var result = MelaImportResult()
        var total: UInt64 = 0
        for entry in archive where entry.type == .file && entry.path.hasSuffix(".melarecipe") {
            total += entry.uncompressedSize
            guard total <= Self.maximumArchiveBytes else {
                throw MelaImportError.tooLarge(url.lastPathComponent)
            }
            guard entry.uncompressedSize <= Self.maximumEntryBytes else {
                result.failures.append(entry.path)
                continue
            }
            var data = Data()
            do {
                _ = try archive.extract(entry) { data.append($0) }
            } catch {
                result.failures.append(entry.path)
                continue
            }
            append(data, named: entry.path, to: &result)
        }
        result.recipes.sort { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        return result
    }

    private func append(_ data: Data, named name: String, to result: inout MelaImportResult) {
        guard let mela = try? JSONDecoder().decode(MelaRecipe.self, from: data) else {
            result.failures.append(name)
            return
        }
        result.recipes.append(draft(from: mela))
    }

    func draft(from mela: MelaRecipe) -> RecipeDraft {
        var draft = RecipeDraft(title: mela.title.trimmingCharacters(in: .whitespacesAndNewlines))
        draft.summary = mela.text ?? ""
        draft.ingredients = RecipeLine.parse(mela.ingredients ?? "")
        draft.steps = RecipeLine.parse(mela.instructions ?? "")
        draft.servingsNote = mela.yield ?? ""
        draft.servings = ServingsParser.servings(from: mela.yield)
        draft.prepMinutes = DurationParser.minutes(from: mela.prepTime)
        draft.cookMinutes = DurationParser.minutes(from: mela.cookTime)
        draft.totalMinutes = DurationParser.minutes(from: mela.totalTime)
        draft.notes = mela.notes ?? ""
        draft.nutrition = NutritionParser.nutrition(from: mela.nutrition)
        draft.isFavorite = mela.favorite ?? false
        draft.createdAt = mela.date.map(Date.init(timeIntervalSinceReferenceDate:))
        draft.importID = mela.id
        draft.photos = (mela.images ?? []).compactMap { Data(base64Encoded: $0, options: .ignoreUnknownCharacters) }

        let link = (mela.link ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if let url = LinkClassifier.webURL(link) {
            if LinkClassifier.isVideo(url) { draft.videoURL = url } else { draft.sourceURL = url }
        } else {
            draft.sourceName = link
        }
        draft.tags = RecipeTagger().suggestTags(for: draft, categories: mela.categories ?? [])
        return draft
    }
}
