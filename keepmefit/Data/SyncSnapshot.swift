import Foundation
import KeepMeFitCore
import SwiftData

/// Turns everything that syncs into JSON, and writes received JSON back.
struct SyncSnapshot {
    let context: ModelContext

    private static let settingsKey = SyncKey(.settings, "planner")

    /// Fetch errors are thrown, never read as empty: a missing item counts as
    /// deleted, and the deletion would be sent to the server.
    func current() throws -> [SyncKey: Data] {
        var items: [SyncKey: Data] = [:]
        for record in try context.fetch(FetchDescriptor<RecipeRecord>()) {
            items[SyncKey(.recipe, record.id.uuidString)] = try encode(RecipeData(record))
        }
        for entry in try context.fetch(FetchDescriptor<PlanEntry>()) {
            items[SyncKey(.plan, entry.id.uuidString)] = try encode(PlanData(entry))
        }
        for meal in try context.fetch(FetchDescriptor<MealLog>()) {
            items[SyncKey(.log, meal.id.uuidString)] = try encode(LogData(meal))
        }
        for item in try context.fetch(FetchDescriptor<PantryItem>()) {
            items[SyncKey(.pantry, item.key)] = try encode(PantryData(item))
        }
        for item in try context.fetch(FetchDescriptor<CatalogueItem>()) {
            items[SyncKey(.catalogue, item.id.uuidString)] = try encode(CatalogueData(item))
        }
        for extra in try context.fetch(FetchDescriptor<ShoppingExtra>()) {
            items[SyncKey(.extra, extra.key)] = try encode(ExtraData(key: extra.key, addedAt: extra.addedAt))
        }
        if UserDefaults.standard.data(forKey: Preferences.plannerKey) != nil {
            items[Self.settingsKey] = try encode(SettingsData(Preferences.planner))
        }
        return items
    }

    func apply(_ changes: [SyncChange]) throws {
        var recipes = try index(RecipeRecord.self) { $0.id.uuidString }
        var plans = try index(PlanEntry.self) { $0.id.uuidString }
        var logs = try index(MealLog.self) { $0.id.uuidString }
        var pantry = try index(PantryItem.self) { $0.key }
        var catalogue = try index(CatalogueItem.self) { $0.id.uuidString }
        var extras = try index(ShoppingExtra.self) { $0.key }

        for change in changes {
            let id = change.key.id
            switch change.key.kind {
            case .recipe: try apply(change, to: &recipes, RecipeData.self) { $1.write(to: $0, in: context) } make: { $0.record() }
            case .plan: try apply(change, to: &plans, PlanData.self) { $1.write(to: $0) } make: { $0.entry() }
            case .log: try apply(change, to: &logs, LogData.self) { $1.write(to: $0) } make: { $0.meal() }
            case .pantry: try apply(change, to: &pantry, PantryData.self) { $1.write(to: $0) } make: { PantryItem(key: $0.key) }
            case .catalogue: try apply(change, to: &catalogue, CatalogueData.self) { $1.write(to: $0) } make: { $0.item() }
            case .extra:
                try apply(change, to: &extras, ExtraData.self) { $0.addedAt = $1.addedAt } make: { ShoppingExtra(key: $0.key) }
            case .settings:
                guard id == Self.settingsKey.id, let payload = change.payload else { continue }
                let settings = try JSONDecoder().decode(SettingsData.self, from: payload).settings
                UserDefaults.standard.set(Preferences.data(for: settings), forKey: Preferences.plannerKey)
            }
        }
        try context.save()
    }

    private func apply<Model: PersistentModel, Value: Decodable>(
        _ change: SyncChange, to models: inout [String: Model], _ type: Value.Type,
        write: (Model, Value) -> Void, make: (Value) -> Model
    ) throws {
        let id = change.key.id
        guard let payload = change.payload else {
            if let model = models.removeValue(forKey: id) { context.delete(model) }
            return
        }
        let value = try JSONDecoder().decode(Value.self, from: payload)
        let model: Model
        if let existing = models[id] {
            model = existing
        } else {
            model = make(value)
            context.insert(model)
            models[id] = model
        }
        write(model, value)
    }

    private func index<Model: PersistentModel>(_ type: Model.Type, by id: (Model) -> String) throws -> [String: Model] {
        Dictionary(try context.fetch(FetchDescriptor<Model>()).map { (id($0), $0) }, uniquingKeysWith: { first, _ in first })
    }

    /// Sorted keys, so the same data always gives the same bytes.
    private func encode(_ value: some Encodable) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return try encoder.encode(value)
    }
}

// MARK: - What goes over the wire

private struct RecipeData: Codable {
    var id: UUID
    var importID: String?
    var title, summary, ingredientsText, stepsText, servingsNote, sourceName, notes: String
    var servings, prepMinutes, cookMinutes, totalMinutes: Int?
    var videoURL, sourceURL: URL?
    var calories, protein, carbs, fat, fiber: Double?
    var nutritionIsEstimate: Bool
    var mealSlots: [String]
    var diet, mainProtein: String?
    var isFavorite: Bool
    var createdAt, updatedAt: Date
    var tagsReviewedAt: Date?
    var photos: [Data]

    init(_ record: RecipeRecord) {
        id = record.id
        importID = record.importID
        title = record.title
        summary = record.summary
        ingredientsText = record.ingredientsText
        stepsText = record.stepsText
        servingsNote = record.servingsNote
        sourceName = record.sourceName
        notes = record.notes
        servings = record.servings
        prepMinutes = record.prepMinutes
        cookMinutes = record.cookMinutes
        totalMinutes = record.totalMinutes
        videoURL = record.videoURL
        sourceURL = record.sourceURL
        calories = record.calories
        protein = record.protein
        carbs = record.carbs
        fat = record.fat
        fiber = record.fiber
        nutritionIsEstimate = record.nutritionIsEstimate
        mealSlots = record.mealSlotsRaw
        diet = record.dietRaw
        mainProtein = record.mainProteinRaw
        isFavorite = record.isFavorite
        createdAt = record.createdAt
        updatedAt = record.updatedAt
        tagsReviewedAt = record.tagsReviewedAt
        photos = record.photos.sorted { $0.position < $1.position }.map(\.data)
    }

    func record() -> RecipeRecord {
        RecipeRecord(draft: RecipeDraft(title: title))
    }

    func write(to record: RecipeRecord, in context: ModelContext) {
        record.id = id
        record.importID = importID
        record.title = title
        record.summary = summary
        record.ingredientsText = ingredientsText
        record.stepsText = stepsText
        record.servingsNote = servingsNote
        record.sourceName = sourceName
        record.notes = notes
        record.servings = servings
        record.prepMinutes = prepMinutes
        record.cookMinutes = cookMinutes
        record.totalMinutes = totalMinutes
        record.videoURL = videoURL
        record.sourceURL = sourceURL
        record.calories = calories
        record.protein = protein
        record.carbs = carbs
        record.fat = fat
        record.fiber = fiber
        record.nutritionIsEstimate = nutritionIsEstimate
        record.mealSlotsRaw = mealSlots
        record.dietRaw = diet
        record.mainProteinRaw = mainProtein
        record.isFavorite = isFavorite
        record.createdAt = createdAt
        record.updatedAt = updatedAt
        record.tagsReviewedAt = tagsReviewedAt
        if record.photos.sorted(by: { $0.position < $1.position }).map(\.data) != photos {
            record.photos.forEach(context.delete)
            record.photos = photos.enumerated().map { RecipePhoto(data: $0.element, position: $0.offset) }
        }
    }
}

private struct PlanData: Codable {
    var id, recipeID: UUID
    var dayNumber: Int
    var slot, status: String
    var isLocked, isLeftover: Bool

    init(_ entry: PlanEntry) {
        id = entry.id
        recipeID = entry.recipeID
        dayNumber = entry.dayNumber
        slot = entry.slotRaw
        status = entry.statusRaw
        isLocked = entry.isLocked
        isLeftover = entry.isLeftover
    }

    func entry() -> PlanEntry {
        PlanEntry(day: Day(number: dayNumber), slot: .dinner, recipeID: recipeID)
    }

    func write(to entry: PlanEntry) {
        entry.id = id
        entry.recipeID = recipeID
        entry.dayNumber = dayNumber
        entry.slotRaw = slot
        entry.statusRaw = status
        entry.isLocked = isLocked
        entry.isLeftover = isLeftover
    }
}

private struct LogData: Codable {
    var id: UUID
    var recipeID, planEntryID: UUID?
    var dayNumber: Int
    var slot, title: String
    var portions: Double
    var isLeftover: Bool
    var mainProtein: String?
    var calories, protein, carbs, fat: Double?
    var loggedAt: Date

    init(_ meal: MealLog) {
        id = meal.id
        recipeID = meal.recipeID
        planEntryID = meal.planEntryID
        dayNumber = meal.dayNumber
        slot = meal.slotRaw
        title = meal.title
        portions = meal.portions
        isLeftover = meal.isLeftover
        mainProtein = meal.proteinRaw
        calories = meal.calories
        protein = meal.protein
        carbs = meal.carbs
        fat = meal.fat
        loggedAt = meal.loggedAt
    }

    func meal() -> MealLog {
        MealLog(day: Day(number: dayNumber), slot: .dinner, title: title, portions: portions)
    }

    func write(to meal: MealLog) {
        meal.id = id
        meal.recipeID = recipeID
        meal.planEntryID = planEntryID
        meal.dayNumber = dayNumber
        meal.slotRaw = slot
        meal.title = title
        meal.portions = portions
        meal.isLeftover = isLeftover
        meal.proteinRaw = mainProtein
        meal.calories = calories
        meal.protein = protein
        meal.carbs = carbs
        meal.fat = fat
        meal.loggedAt = loggedAt
    }
}

private struct PantryData: Codable {
    var key, level: String
    var boughtDays, usedDays: [Int]

    init(_ item: PantryItem) {
        key = item.key
        level = item.levelRaw
        boughtDays = item.boughtDays
        usedDays = item.usedDays
    }

    func write(to item: PantryItem) {
        item.levelRaw = level
        item.boughtDays = boughtDays
        item.usedDays = usedDays
    }
}

private struct CatalogueData: Codable {
    var id: UUID
    var key, name, packSize, store: String
    var url: URL
    var addedAt: Date

    init(_ item: CatalogueItem) {
        id = item.id
        key = item.key
        name = item.name
        packSize = item.packSize
        store = item.storeRaw
        url = item.url
        addedAt = item.addedAt
    }

    func item() -> CatalogueItem {
        CatalogueItem(id: id, key: key, name: name, packSize: packSize, url: url, storeRaw: store, addedAt: addedAt)
    }

    func write(to item: CatalogueItem) {
        item.key = key
        item.name = name
        item.packSize = packSize
        item.storeRaw = store
        item.url = url
        item.addedAt = addedAt
    }
}

private struct ExtraData: Codable {
    var key: String
    var addedAt: Date
}

/// The planner settings with their sets in a fixed order.
private struct SettingsData: Codable {
    var slots, diets: [String]
    var weekdayMinutesLimit: Int?
    var servingsPerMeal: Int
    var usesLeftovers: Bool

    init(_ settings: PlannerSettings) {
        slots = settings.slots.map(\.rawValue).sorted()
        diets = settings.diets.map(\.rawValue).sorted()
        weekdayMinutesLimit = settings.weekdayMinutesLimit
        servingsPerMeal = settings.servingsPerMeal
        usesLeftovers = settings.usesLeftovers
    }

    var settings: PlannerSettings {
        var settings = PlannerSettings()
        settings.slots = Set(slots.compactMap(MealSlot.init(rawValue:)))
        settings.diets = Set(diets.compactMap(Diet.init(rawValue:)))
        settings.weekdayMinutesLimit = weekdayMinutesLimit
        settings.servingsPerMeal = servingsPerMeal
        settings.usesLeftovers = usesLeftovers
        return settings
    }
}
