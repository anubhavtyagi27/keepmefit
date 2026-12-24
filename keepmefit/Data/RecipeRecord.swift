import Foundation
import KeepMeFitCore
import SwiftData

/// A stored recipe. Lists and tags are kept as plain strings so the schema maps
/// directly onto database columns when sync is added.
@Model
final class RecipeRecord {
    @Attribute(.unique) var id: UUID
    var importID: String?
    var title: String
    var summary: String
    var ingredientsText: String
    var stepsText: String
    var servings: Int?
    var servingsNote: String
    var prepMinutes: Int?
    var cookMinutes: Int?
    var totalMinutes: Int?
    var videoURL: URL?
    var sourceURL: URL?
    var sourceName: String
    var notes: String
    var calories: Double?
    var protein: Double?
    var carbs: Double?
    var fat: Double?
    var fiber: Double?
    /// Whether the values above were worked out here rather than published.
    var nutritionIsEstimate: Bool = false
    var mealSlotsRaw: [String]
    var dietRaw: String?
    var mainProteinRaw: String?
    var isFavorite: Bool
    var createdAt: Date
    var updatedAt: Date
    /// When someone last confirmed the tags. `nil` means they are still guesses.
    var tagsReviewedAt: Date?
    @Relationship(deleteRule: .cascade, inverse: \RecipePhoto.recipe)
    var photos: [RecipePhoto] = []

    init(draft: RecipeDraft) {
        id = UUID()
        importID = draft.importID
        title = draft.title
        summary = ""
        ingredientsText = ""
        stepsText = ""
        servingsNote = ""
        sourceName = ""
        notes = ""
        mealSlotsRaw = []
        isFavorite = false
        createdAt = draft.createdAt ?? .now
        updatedAt = .now
        apply(draft)
    }

    var tags: RecipeTags {
        get {
            RecipeTags(
                mealSlots: Set(mealSlotsRaw.compactMap(MealSlot.init(rawValue:))),
                diet: dietRaw.flatMap(Diet.init(rawValue:)),
                mainProtein: mainProteinRaw.flatMap(MainProtein.init(rawValue:))
            )
        }
        set {
            mealSlotsRaw = MealSlot.allCases.filter(newValue.mealSlots.contains).map(\.rawValue)
            dietRaw = newValue.diet?.rawValue
            mainProteinRaw = newValue.mainProtein?.rawValue
        }
    }

    var nutrition: Nutrition {
        Nutrition(calories: calories, protein: protein, carbs: carbs, fat: fat, fiber: fiber)
    }

    var ingredients: [RecipeLine] { RecipeLine.parse(ingredientsText) }
    var steps: [RecipeLine] { RecipeLine.parse(stepsText) }
    var needsTagReview: Bool { tagsReviewedAt == nil }

    var coverPhoto: Data? {
        photos.min { $0.position < $1.position }?.data
    }

    /// The recipe as an editable value.
    var draft: RecipeDraft {
        var draft = RecipeDraft(title: title)
        draft.summary = summary
        draft.ingredients = ingredients
        draft.steps = steps
        draft.servings = servings
        draft.servingsNote = servingsNote
        draft.prepMinutes = prepMinutes
        draft.cookMinutes = cookMinutes
        draft.totalMinutes = totalMinutes
        draft.videoURL = videoURL
        draft.sourceURL = sourceURL
        draft.sourceName = sourceName
        draft.notes = notes
        draft.nutrition = nutrition
        draft.tags = tags
        draft.isFavorite = isFavorite
        draft.createdAt = createdAt
        draft.importID = importID
        draft.photos = photos.sorted { $0.position < $1.position }.map(\.data)
        return draft
    }

    /// Copies everything except the photos, which are managed separately.
    func apply(_ draft: RecipeDraft) {
        title = draft.title
        summary = draft.summary
        ingredientsText = RecipeLine.text(from: draft.ingredients)
        stepsText = RecipeLine.text(from: draft.steps)
        servings = draft.servings
        servingsNote = draft.servingsNote
        prepMinutes = draft.prepMinutes
        cookMinutes = draft.cookMinutes
        totalMinutes = draft.totalMinutes
        videoURL = draft.videoURL
        sourceURL = draft.sourceURL
        sourceName = draft.sourceName
        notes = draft.notes
        if draft.nutrition != nutrition { nutritionIsEstimate = false }
        calories = draft.nutrition.calories
        protein = draft.nutrition.protein
        carbs = draft.nutrition.carbs
        fat = draft.nutrition.fat
        fiber = draft.nutrition.fiber
        tags = draft.tags
        isFavorite = draft.isFavorite
        updatedAt = .now
    }
}

@Model
final class RecipePhoto {
    @Attribute(.externalStorage) var data: Data
    var position: Int
    var recipe: RecipeRecord?

    init(data: Data, position: Int) {
        self.data = data
        self.position = position
    }
}
