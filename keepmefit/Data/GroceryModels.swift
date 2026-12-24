import Foundation
import KeepMeFitCore
import SwiftData

@Model
final class PantryItem {
    @Attribute(.unique) var key: String
    var levelRaw: String
    var boughtDays: [Int]
    var usedDays: [Int]

    init(key: String, level: StockLevel = .have) {
        self.key = key
        levelRaw = level.rawValue
        boughtDays = []
        usedDays = []
    }

    var level: StockLevel {
        get { StockLevel(rawValue: levelRaw) ?? .have }
        set { levelRaw = newValue.rawValue }
    }

    var state: PantryState {
        PantryState(key: key, level: level,
                    bought: boughtDays.sorted().map { Day(number: $0) },
                    used: usedDays.sorted().map { Day(number: $0) })
    }
}

/// The brand and pack someone prefers for an ingredient.
@Model
final class CatalogueItem {
    @Attribute(.unique) var id: UUID
    var key: String
    var name: String
    var packSize: String
    var url: URL
    var storeRaw: String
    var addedAt: Date

    init(key: String, name: String, packSize: String, link: ProductLink) {
        id = UUID()
        self.key = key
        self.name = name
        self.packSize = packSize
        url = link.url
        storeRaw = link.store.rawValue
        addedAt = .now
    }

    /// For a copy received from another device.
    init(id: UUID, key: String, name: String, packSize: String, url: URL, storeRaw: String, addedAt: Date) {
        self.id = id
        self.key = key
        self.name = name
        self.packSize = packSize
        self.url = url
        self.storeRaw = storeRaw
        self.addedAt = addedAt
    }

    var store: Store { Store(rawValue: storeRaw) ?? .other }
}

/// Something added to the shopping list by hand.
@Model
final class ShoppingExtra {
    @Attribute(.unique) var key: String
    var addedAt: Date

    init(key: String) {
        self.key = key
        addedAt = .now
    }
}
