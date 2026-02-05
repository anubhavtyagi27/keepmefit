import Foundation
import HealthKit
import Combine

@MainActor
class HealthKitManager: ObservableObject {
    private let healthStore = HKHealthStore()
    
    @Published var isAuthorized = false
    @Published var lastWeightSync: Date?
    @Published var lastCaloriesSync: Date?
    @Published var lastNutritionExport: Date?
    @Published var currentWeight: Double?
    @Published var todayCaloriesBurned: Int = 0
    
    private let apiClient = APIClient.shared
    
    init() {
        checkAuthorization()
    }
    
    func checkAuthorization() {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        
        let weightType = HKObjectType.quantityType(forIdentifier: .bodyMass)!
        let status = healthStore.authorizationStatus(for: weightType)
        isAuthorized = status == .sharingAuthorized
    }
    
    func requestAuthorization() {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        
        let typesToRead: Set<HKObjectType> = [
            HKObjectType.quantityType(forIdentifier: .bodyMass)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKObjectType.quantityType(forIdentifier: .basalEnergyBurned)!
        ]
        
        let typesToWrite: Set<HKSampleType> = [
            HKObjectType.quantityType(forIdentifier: .dietaryEnergyConsumed)!,
            HKObjectType.quantityType(forIdentifier: .dietaryProtein)!,
            HKObjectType.quantityType(forIdentifier: .dietaryCarbohydrates)!,
            HKObjectType.quantityType(forIdentifier: .dietaryFatTotal)!
        ]
        
        healthStore.requestAuthorization(toShare: typesToWrite, read: typesToRead) { success, error in
            DispatchQueue.main.async {
                self.isAuthorized = success
                if success {
                    self.syncAll()
                }
            }
        }
    }
    
    func syncAll() {
        fetchLatestWeight()
        fetchTodayCaloriesBurned()
    }
    
    func fetchLatestWeight() {
        let weightType = HKQuantityType.quantityType(forIdentifier: .bodyMass)!
        
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
        let query = HKSampleQuery(
            sampleType: weightType,
            predicate: nil,
            limit: 1,
            sortDescriptors: [sortDescriptor]
        ) { _, samples, _ in
            guard let sample = samples?.first as? HKQuantitySample else { return }
            
            let weightKg = sample.quantity.doubleValue(for: .gramUnit(with: .kilo))
            
            DispatchQueue.main.async {
                self.currentWeight = weightKg
                self.lastWeightSync = Date()
            }
            
            Task {
                try? await self.apiClient.syncWeight(weight: weightKg, date: sample.startDate)
            }
        }
        
        healthStore.execute(query)
    }
    
    func fetchTodayCaloriesBurned() {
        let activeEnergyType = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned)!
        let basalEnergyType = HKQuantityType.quantityType(forIdentifier: .basalEnergyBurned)!
        
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: startOfDay, end: Date())
        
        var totalCalories = 0.0
        let group = DispatchGroup()
        
        for energyType in [activeEnergyType, basalEnergyType] {
            group.enter()
            
            let query = HKStatisticsQuery(
                quantityType: energyType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, result, _ in
                if let sum = result?.sumQuantity() {
                    totalCalories += sum.doubleValue(for: .kilocalorie())
                }
                group.leave()
            }
            
            healthStore.execute(query)
        }
        
        group.notify(queue: .main) {
            self.todayCaloriesBurned = Int(totalCalories)
            self.lastCaloriesSync = Date()
            
            Task {
                try? await self.apiClient.syncCaloriesBurned(
                    caloriesBurned: Int(totalCalories),
                    date: Date()
                )
            }
        }
    }
    
    func exportNutritionData() {
        guard let userId = UserDefaults.standard.string(forKey: "userId") else { return }
        
        Task {
            do {
                let meals = try await apiClient.getMeals(for: Date())
                
                for meal in meals {
                    await saveNutritionToHealthKit(meal: meal)
                }
                
                await MainActor.run {
                    self.lastNutritionExport = Date()
                }
                
            } catch {
                print("Export error: \(error)")
            }
        }
    }
    
    private func saveNutritionToHealthKit(meal: Meal) async {
        let energyType = HKQuantityType.quantityType(forIdentifier: .dietaryEnergyConsumed)!
        let proteinType = HKQuantityType.quantityType(forIdentifier: .dietaryProtein)!
        let carbsType = HKQuantityType.quantityType(forIdentifier: .dietaryCarbohydrates)!
        let fatType = HKQuantityType.quantityType(forIdentifier: .dietaryFatTotal)!
        
        let samples = [
            HKQuantitySample(
                type: energyType,
                quantity: HKQuantity(unit: .kilocalorie(), doubleValue: Double(meal.calories)),
                start: meal.loggedAt,
                end: meal.loggedAt
            ),
            HKQuantitySample(
                type: proteinType,
                quantity: HKQuantity(unit: .gram(), doubleValue: meal.protein),
                start: meal.loggedAt,
                end: meal.loggedAt
            ),
            HKQuantitySample(
                type: carbsType,
                quantity: HKQuantity(unit: .gram(), doubleValue: meal.carbs),
                start: meal.loggedAt,
                end: meal.loggedAt
            ),
            HKQuantitySample(
                type: fatType,
                quantity: HKQuantity(unit: .gram(), doubleValue: meal.fat),
                start: meal.loggedAt,
                end: meal.loggedAt
            )
        ]
        
        do {
            try await healthStore.save(samples)
        } catch {
            print("Failed to save nutrition: \(error)")
        }
    }
}
