import Foundation
import SwiftUI
import Combine

@MainActor
class MealStore: ObservableObject {
    @Published var meals: [Meal] = []
    @Published var todayCalories = 0
    @Published var todayProtein: Double = 0
    @Published var todayCarbs: Double = 0
    @Published var todayFat: Double = 0
    @Published var currentStreak = 0
    @Published var caloriesBurned = 0
    @Published var isLoading = false
    
    @AppStorage("dailyCalorieTarget") var dailyTarget = 2000
    @AppStorage("proteinTarget") var proteinTarget = 80
    @AppStorage("carbsTarget") var carbsTarget = 200
    @AppStorage("fatTarget") var fatTarget = 65
    
    var mealsLogged: Int { meals.count }
    
    private let apiClient = APIClient.shared
    
    init() {
        loadMeals(for: Date())
    }
    
    func loadMeals(for date: Date) {
        isLoading = true
        
        Task {
            do {
                let fetchedMeals = try await apiClient.getMeals(for: date)
                
                await MainActor.run {
                    self.meals = fetchedMeals
                    self.calculateTotals()
                    self.isLoading = false
                }
            } catch {
                print("Error loading meals: \(error)")
                await MainActor.run {
                    self.isLoading = false
                }
            }
        }
        
        loadSummary(for: date)
    }
    
    private func loadSummary(for date: Date) {
        Task {
            do {
                let summary = try await apiClient.getDailySummary(for: date)
                
                await MainActor.run {
                    self.caloriesBurned = summary.caloriesBurned
                    self.currentStreak = summary.streakCount
                }
            } catch {
                print("Error loading summary: \(error)")
            }
        }
    }
    
    private func calculateTotals() {
        todayCalories = meals.reduce(0) { $0 + $1.calories }
        todayProtein = meals.reduce(0) { $0 + $1.protein }
        todayCarbs = meals.reduce(0) { $0 + $1.carbs }
        todayFat = meals.reduce(0) { $0 + $1.fat }
    }
    
    func addMeal(
        foodName: String,
        calories: Int,
        protein: Double,
        carbs: Double,
        fat: Double,
        mealType: String,
        source: String
    ) async throws {
        let response = try await apiClient.logMeal(
            foodName: foodName,
            calories: calories,
            protein: protein,
            carbs: carbs,
            fat: fat,
            mealType: mealType,
            source: source
        )
        
        await MainActor.run {
            self.meals.insert(response, at: 0)
            self.calculateTotals()
        }
    }
    
    func deleteMeal(_ meal: Meal) async throws {
        try await apiClient.deleteMeal(id: meal.id)
        
        await MainActor.run {
            self.meals.removeAll { $0.id == meal.id }
            self.calculateTotals()
        }
    }
    
    func refresh() {
        loadMeals(for: Date())
    }
}
