import Foundation

struct Meal: Identifiable, Codable {
    let id: String
    let userId: String
    let foodId: String?
    let foodName: String
    let quantity: Double
    let mealType: String
    let calories: Int
    let protein: Double
    let carbs: Double
    let fat: Double
    let source: String
    let loggedAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case foodId = "food_id"
        case foodName = "food_name"
        case quantity
        case mealType = "meal_type"
        case calories
        case protein
        case carbs
        case fat
        case source
        case loggedAt = "logged_at"
    }
}

struct DailySummary: Identifiable, Codable {
    let id: String
    let userId: String
    let date: String
    let totalCalories: Int
    let totalProtein: Double
    let totalCarbs: Double
    let totalFat: Double
    let caloriesBurned: Int
    let weight: Double?
    let streakCount: Int
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case date
        case totalCalories = "total_calories"
        case totalProtein = "total_protein"
        case totalCarbs = "total_carbs"
        case totalFat = "total_fat"
        case caloriesBurned = "calories_burned"
        case weight
        case streakCount = "streak_count"
    }
}

struct Food: Identifiable, Codable {
    let id: String
    let name: String
    let nameHindi: String?
    let category: String
    let calories: Int
    let protein: Double
    let carbs: Double
    let fat: Double
    let fiber: Double?
    let servingSize: String
    let barcode: String?
    let isCustom: Bool?
    
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case nameHindi = "name_hindi"
        case category
        case calories
        case protein
        case carbs
        case fat
        case fiber
        case servingSize = "serving_size"
        case barcode
        case isCustom = "is_custom"
    }
}

struct User: Identifiable, Codable {
    let id: String
    let appleId: String
    let email: String?
    let name: String?
    let targetWeight: Double?
    let dailyCalorieTarget: Int?
    
    enum CodingKeys: String, CodingKey {
        case id
        case appleId = "apple_id"
        case email
        case name
        case targetWeight = "target_weight"
        case dailyCalorieTarget = "daily_calorie_target"
    }
}
