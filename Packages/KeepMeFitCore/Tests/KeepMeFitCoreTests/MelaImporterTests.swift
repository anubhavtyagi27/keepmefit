import Foundation
import Testing
import ZIPFoundation
@testable import KeepMeFitCore

/// Fixtures are written by the tests, so no real recipe text is stored in the repo.
@Suite struct MelaImporterTests {
    private let folder: URL

    init() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    private let sample = """
    {"id":"sample-1","title":" Test Soup ","yield":"Serves 2","prepTime":"5min","totalTime":"1h",
     "ingredients":"1 onion\\n200 g paneer","instructions":"Chop.\\nSimmer.",
     "link":"https://youtu.be/abc","images":["aGVsbG8="],"date":0,"favorite":true,"wantToCook":false}
    """

    private func write(_ text: String, to name: String) throws -> URL {
        let url = folder.appendingPathComponent(name)
        try Data(text.utf8).write(to: url)
        return url
    }

    @Test func singleRecipe() throws {
        let result = try MelaImporter().importFile(at: write(sample, to: "a.melarecipe"))
        let recipe = try #require(result.recipes.first)
        #expect(recipe.title == "Test Soup")
        #expect(recipe.servings == 2)
        #expect(recipe.totalMinutes == 60)
        #expect(recipe.ingredients.count == 2)
        #expect(recipe.steps.map(\.text) == ["Chop.", "Simmer."])
        #expect(recipe.videoURL?.absoluteString == "https://youtu.be/abc")
        #expect(recipe.sourceURL == nil)
        #expect(recipe.photos == [Data("hello".utf8)])
        #expect(recipe.createdAt == Date(timeIntervalSinceReferenceDate: 0))
        #expect(recipe.isFavorite)
        #expect(recipe.tags.mainProtein == .paneer)
        #expect(result.failures.isEmpty)
    }

    @Test(arguments: [false, true])
    func archiveSkipsBrokenEntries(compressed: Bool) throws {
        let method: CompressionMethod = compressed ? .deflate : .none
        let good = try write(sample, to: "good.melarecipe")
        let bad = try write("not json", to: "bad.melarecipe")
        let url = folder.appendingPathComponent("all.melarecipes")
        let archive = try Archive(url: url, accessMode: .create)
        for file in [good, bad] {
            try archive.addEntry(with: file.lastPathComponent, fileURL: file, compressionMethod: method)
        }
        let result = try MelaImporter().importFile(at: url)
        #expect(result.recipes.map(\.title) == ["Test Soup"])
        #expect(result.failures == ["bad.melarecipe"])
    }

    @Test func otherFilesAreRefused() throws {
        let url = try write("x", to: "a.txt")
        #expect(throws: MelaImportError.unsupportedFile("a.txt")) {
            try MelaImporter().importFile(at: url)
        }
    }
}
