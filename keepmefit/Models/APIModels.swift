import Foundation

struct FoodItem: Identifiable, Codable {
    let id: String
    let name: String
    let nameHindi: String?
    let category: String
    let calories: Int
    let protein: Double
    let carbs: Double
    let fat: Double
    let servingSize: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case nameHindi = "name_hindi"
        case category
        case calories
        case protein
        case carbs
        case fat
        case servingSize = "serving_size"
    }
}

struct ParsedFoodItem: Identifiable, Codable {
    let id: UUID
    let name: String
    let quantity: Int
    let unit: String
    let calories: Int
    
    init(id: UUID = UUID(), name: String, quantity: Int, unit: String, calories: Int) {
        self.id = id
        self.name = name
        self.quantity = quantity
        self.unit = unit
        self.calories = calories
    }
    
    enum CodingKeys: String, CodingKey {
        case name, quantity, unit, calories
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = UUID()
        self.name = try container.decode(String.self, forKey: .name)
        self.quantity = try container.decode(Int.self, forKey: .quantity)
        self.unit = try container.decode(String.self, forKey: .unit)
        self.calories = try container.decode(Int.self, forKey: .calories)
    }
}

struct BarcodeProduct: Identifiable, Codable {
    let id: UUID
    let barcode: String
    let name: String
    let brand: String?
    let servingSize: String
    let calories: Int
    let protein: Double
    let carbs: Double
    let fat: Double
    let fiber: Double
    
    init(barcode: String, name: String, brand: String?, servingSize: String, calories: Int, protein: Double, carbs: Double, fat: Double, fiber: Double) {
        self.id = UUID()
        self.barcode = barcode
        self.name = name
        self.brand = brand
        self.servingSize = servingSize
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.fiber = fiber
    }
    
    enum CodingKeys: String, CodingKey {
        case barcode, name, brand, calories, protein, carbs, fat, fiber
        case servingSize = "serving_size"
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = UUID()
        self.barcode = try container.decode(String.self, forKey: .barcode)
        self.name = try container.decode(String.self, forKey: .name)
        self.brand = try container.decodeIfPresent(String.self, forKey: .brand)
        self.servingSize = try container.decodeIfPresent(String.self, forKey: .servingSize) ?? "100g"
        self.calories = try container.decode(Int.self, forKey: .calories)
        self.protein = try container.decode(Double.self, forKey: .protein)
        self.carbs = try container.decode(Double.self, forKey: .carbs)
        self.fat = try container.decode(Double.self, forKey: .fat)
        self.fiber = try container.decodeIfPresent(Double.self, forKey: .fiber) ?? 0
    }
}

struct FoodAnalysis: Identifiable, Codable {
    let id: UUID
    let name: String
    let nameHindi: String?
    let calories: Int
    let protein: Double
    let carbs: Double
    let fat: Double
    let confidence: String
    
    init(name: String, nameHindi: String?, calories: Int, protein: Double, carbs: Double, fat: Double, confidence: String) {
        self.id = UUID()
        self.name = name
        self.nameHindi = nameHindi
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.confidence = confidence
    }
    
    enum CodingKeys: String, CodingKey {
        case name
        case nameHindi = "name_hindi"
        case calories, protein, carbs, fat, confidence
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = UUID()
        self.name = try container.decode(String.self, forKey: .name)
        self.nameHindi = try container.decodeIfPresent(String.self, forKey: .nameHindi)
        self.calories = try container.decode(Int.self, forKey: .calories)
        self.protein = try container.decode(Double.self, forKey: .protein)
        self.carbs = try container.decode(Double.self, forKey: .carbs)
        self.fat = try container.decode(Double.self, forKey: .fat)
        self.confidence = try container.decode(String.self, forKey: .confidence)
    }
}
