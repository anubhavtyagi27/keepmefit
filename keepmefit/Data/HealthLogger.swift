import HealthKit
import KeepMeFitCore
import OSLog

/// Copies logged meals into Apple Health. Nothing is read from Health.
struct HealthLogger {
    private static let store = HKHealthStore()
    private static let log = Logger(subsystem: "com.anubhav.keepmefit", category: "health")

    private static let types: [(HKQuantityTypeIdentifier, HKUnit, KeyPath<MealLog, Double?>)] = [
        (.dietaryEnergyConsumed, .kilocalorie(), \.calories),
        (.dietaryProtein, .gram(), \.protein),
        (.dietaryCarbohydrates, .gram(), \.carbs),
        (.dietaryFatTotal, .gram(), \.fat)
    ]

    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    static func requestAccess() async -> Bool {
        guard isAvailable else { return false }
        do {
            try await store.requestAuthorization(
                toShare: Set(types.map { HKQuantityType($0.0) }), read: [])
            return true
        } catch {
            log.error("Health access failed: \(error)")
            return false
        }
    }

    /// Writes whatever nutrition the meal has. Meals with none are not written.
    static func add(_ meal: MealLog) {
        guard isAvailable, Preferences.writesToHealth else { return }
        let hour = [MealSlot.breakfast: 9, .lunch: 13, .snack: 17, .dinner: 20][meal.slot] ?? 12
        let when = min(Calendar.current.date(bySettingHour: hour, minute: 0, second: 0,
                                             of: meal.day.date()) ?? .now, .now)
        let samples = types.compactMap { identifier, unit, value -> HKQuantitySample? in
            guard let amount = meal[keyPath: value] else { return nil }
            return HKQuantitySample(
                type: HKQuantityType(identifier),
                quantity: HKQuantity(unit: unit, doubleValue: amount * meal.portions),
                start: when, end: when,
                metadata: [HKMetadataKeyExternalUUID: meal.id.uuidString,
                           HKMetadataKeyFoodType: meal.title]
            )
        }
        guard !samples.isEmpty else { return }
        Task {
            do {
                try await store.save(samples)
            } catch {
                log.error("Could not write to Health: \(error)")
            }
        }
    }

    static func remove(mealID: UUID) {
        guard isAvailable else { return }
        let predicate = HKQuery.predicateForObjects(
            withMetadataKey: HKMetadataKeyExternalUUID, allowedValues: [mealID.uuidString])
        Task {
            for (identifier, _, _) in types {
                // Fails harmlessly when access was never granted.
                _ = try? await store.deleteObjects(of: HKQuantityType(identifier), predicate: predicate)
            }
        }
    }
}
