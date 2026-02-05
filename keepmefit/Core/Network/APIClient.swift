import Foundation

class APIClient {
    static let shared = APIClient()
    
    private let baseURL: String
    private let session: URLSession
    
    private init() {
        if let urlFromBundle = Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String, !urlFromBundle.isEmpty {
            self.baseURL = urlFromBundle
        } else if let urlFromEnv = ProcessInfo.processInfo.environment["API_BASE_URL"] {
            self.baseURL = urlFromEnv
        } else {
            self.baseURL = "https://keepmefit.replit.app"
        }
        
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        self.session = URLSession(configuration: config)
    }
    
    private var authToken: String? {
        UserDefaults.standard.string(forKey: "authToken")
    }
    
    private func makeRequest(
        path: String,
        method: String = "GET",
        body: [String: Any]? = nil
    ) async throws -> Data {
        guard let url = URL(string: "\(baseURL)\(path)") else {
            throw APIError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        if let token = authToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        
        if let body = body {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        
        guard 200..<300 ~= httpResponse.statusCode else {
            throw APIError.httpError(statusCode: httpResponse.statusCode)
        }
        
        return data
    }
    
    func signInWithApple(identityToken: String, userName: String?, userEmail: String?) async throws -> AuthResponse {
        var body: [String: Any] = ["identityToken": identityToken]
        
        if let name = userName, let email = userEmail {
            body["user"] = [
                "name": ["firstName": name.components(separatedBy: " ").first ?? name],
                "email": email
            ]
        }
        
        let data = try await makeRequest(path: "/api/auth/apple", method: "POST", body: body)
        return try JSONDecoder().decode(AuthResponse.self, from: data)
    }
    
    func searchFoods(query: String, category: String? = nil) async throws -> [Food] {
        var path = "/api/food?search=\(query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query)"
        if let category = category {
            path += "&category=\(category)"
        }
        
        let data = try await makeRequest(path: path)
        return try JSONDecoder().decode([Food].self, from: data)
    }
    
    func getMeals(for date: Date) async throws -> [Meal] {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateString = formatter.string(from: date)
        
        let data = try await makeRequest(path: "/api/meals?date=\(dateString)")
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode([Meal].self, from: data)
    }
    
    func logMeal(
        foodName: String,
        calories: Int,
        protein: Double,
        carbs: Double,
        fat: Double,
        mealType: String,
        source: String
    ) async throws -> Meal {
        let body: [String: Any] = [
            "food_name": foodName,
            "calories": calories,
            "protein": protein,
            "carbs": carbs,
            "fat": fat,
            "meal_type": mealType,
            "source": source
        ]
        
        let data = try await makeRequest(path: "/api/meals", method: "POST", body: body)
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(Meal.self, from: data)
    }
    
    func deleteMeal(id: String) async throws {
        _ = try await makeRequest(path: "/api/meals/\(id)", method: "DELETE")
    }
    
    func getDailySummary(for date: Date) async throws -> DailySummary {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let dateString = formatter.string(from: date)
        
        let data = try await makeRequest(path: "/api/meals/summary?date=\(dateString)")
        return try JSONDecoder().decode(DailySummary.self, from: data)
    }
    
    func lookupBarcode(_ code: String) async throws -> BarcodeProduct {
        let data = try await makeRequest(path: "/api/barcode/\(code)")
        return try JSONDecoder().decode(BarcodeProduct.self, from: data)
    }
    
    func analyzeImage(base64Image: String) async throws -> FoodAnalysisResponse {
        let body: [String: Any] = ["image": base64Image]
        let data = try await makeRequest(path: "/api/vision/analyze", method: "POST", body: body)
        return try JSONDecoder().decode(FoodAnalysisResponse.self, from: data)
    }
    
    func parseText(_ text: String) async throws -> ParsedFoodResponse {
        let body: [String: Any] = ["text": text]
        let data = try await makeRequest(path: "/api/vision/parse-text", method: "POST", body: body)
        return try JSONDecoder().decode(ParsedFoodResponse.self, from: data)
    }
    
    func syncWeight(weight: Double, date: Date) async throws {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        
        let body: [String: Any] = [
            "weight": weight,
            "date": formatter.string(from: date)
        ]
        
        _ = try await makeRequest(path: "/api/health/sync-weight", method: "POST", body: body)
    }
    
    func syncCaloriesBurned(caloriesBurned: Int, date: Date) async throws {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        
        let body: [String: Any] = [
            "calories_burned": caloriesBurned,
            "date": formatter.string(from: date)
        ]
        
        _ = try await makeRequest(path: "/api/health/sync-calories-burned", method: "POST", body: body)
    }
    
    func getWeightProjection(targetWeight: Double) async throws -> ProjectionResponse {
        let data = try await makeRequest(path: "/api/health/projection?target_weight=\(targetWeight)")
        return try JSONDecoder().decode(ProjectionResponse.self, from: data)
    }
}

enum APIError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case httpError(statusCode: Int)
    case decodingError
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .invalidResponse:
            return "Invalid response from server"
        case .httpError(let statusCode):
            return "Server error (code: \(statusCode))"
        case .decodingError:
            return "Failed to decode response"
        }
    }
}

struct FoodAnalysisResponse: Codable {
    let success: Bool
    let analysis: FoodAnalysisResult?
}

struct FoodAnalysisResult: Codable {
    let name: String
    let nameHindi: String?
    let calories: Int
    let protein: Double
    let carbs: Double
    let fat: Double
    let confidence: String
    
    enum CodingKeys: String, CodingKey {
        case name
        case nameHindi = "name_hindi"
        case calories
        case protein
        case carbs
        case fat
        case confidence
    }
}

struct ParsedFoodResponse: Codable {
    let success: Bool
    let parsed: ParsedResult?
}

struct ParsedResult: Codable {
    let items: [ParsedItem]
    let totalCalories: Int
    
    enum CodingKeys: String, CodingKey {
        case items
        case totalCalories = "total_calories"
    }
}

struct ParsedItem: Codable, Identifiable {
    var id: UUID { UUID() }
    let name: String
    let quantity: Int
    let unit: String
    let calories: Int
    let protein: Double
    let carbs: Double
    let fat: Double
}

struct ProjectionResponse: Codable {
    let targetWeight: Double
    let currentWeight: Double?
    let weightToLose: Double?
    let avgDailyDeficit: Int
    let projectedDays: Int?
    let projectedDate: String?
    let message: String
    
    enum CodingKeys: String, CodingKey {
        case targetWeight = "target_weight"
        case currentWeight = "current_weight"
        case weightToLose = "weight_to_lose"
        case avgDailyDeficit = "avg_daily_deficit"
        case projectedDays = "projected_days"
        case projectedDate = "projected_date"
        case message
    }
}
