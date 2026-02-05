import SwiftUI

struct FoodListView: View {
    @State private var searchText = ""
    @State private var selectedCategory: String? = nil
    @State private var foods: [FoodItem] = []
    @State private var isLoading = false
    @State private var showDemoAlert = false
    
    private let categories = [
        ("breakfast", "Breakfast", "sunrise"),
        ("bread", "Breads", "circle.grid.cross"),
        ("rice", "Rice", "oval.portrait"),
        ("dal", "Dal", "drop"),
        ("sabzi", "Vegetables", "leaf"),
        ("snacks", "Snacks", "takeoutbag.and.cup.and.straw"),
        ("sweets", "Sweets", "birthday.cake"),
        ("beverages", "Beverages", "cup.and.saucer"),
        ("fruits", "Fruits", "apple.logo"),
        ("dairy", "Dairy", "mug")
    ]
    
    var body: some View {
        VStack(spacing: 16) {
            LiquidGlassTextField(
                placeholder: "Search foods...",
                text: $searchText,
                icon: "magnifyingglass"
            )
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    CategoryPill(name: "All", icon: "square.grid.2x2", isSelected: selectedCategory == nil) {
                        withAnimation { selectedCategory = nil }
                        loadFoods()
                    }
                    
                    ForEach(categories, id: \.0) { cat in
                        CategoryPill(name: cat.1, icon: cat.2, isSelected: selectedCategory == cat.0) {
                            withAnimation { selectedCategory = cat.0 }
                            loadFoods()
                        }
                    }
                }
            }
            
            if isLoading {
                VStack {
                    ProgressView()
                    Text("Loading foods...")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxHeight: .infinity)
            } else if foods.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "fork.knife.circle")
                        .font(.system(size: 50))
                        .foregroundStyle(.secondary)
                    Text("No foods found")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxHeight: .infinity)
            } else {
                HStack {
                    Spacer()
                    Text("Demo Mode")
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(.orange.opacity(0.15)))
                }

                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(filteredFoods) { food in
                            FoodItemRow(food: food, onAdd: {
                                showDemoAlert = true
                            })
                        }
                    }
                }
            }
        }
        .onAppear {
            loadFoods()
        }
        .alert("Notice", isPresented: $showDemoAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("This feature requires backend connection. Demo data shown for preview.")
        }
    }
    
    private var filteredFoods: [FoodItem] {
        if searchText.isEmpty {
            return foods
        }
        return foods.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            ($0.nameHindi?.contains(searchText) ?? false)
        }
    }
    
    private func loadFoods() {
        isLoading = true
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            foods = [
                FoodItem(id: "roti", name: "Roti", nameHindi: "रोटी", category: "bread", calories: 71, protein: 2.7, carbs: 15, fat: 0.4, servingSize: "1 piece"),
                FoodItem(id: "paratha", name: "Paratha", nameHindi: "पराठा", category: "bread", calories: 260, protein: 5, carbs: 36, fat: 10, servingSize: "1 piece"),
                FoodItem(id: "dal-tadka", name: "Dal Tadka", nameHindi: "दाल तड़का", category: "dal", calories: 150, protein: 9, carbs: 20, fat: 4, servingSize: "1 bowl"),
                FoodItem(id: "idli", name: "Idli", nameHindi: "इडली", category: "breakfast", calories: 39, protein: 2, carbs: 8, fat: 0.1, servingSize: "1 piece"),
                FoodItem(id: "dosa", name: "Plain Dosa", nameHindi: "डोसा", category: "breakfast", calories: 133, protein: 4, carbs: 22, fat: 3, servingSize: "1 piece"),
                FoodItem(id: "biryani", name: "Chicken Biryani", nameHindi: "चिकन बिरयानी", category: "rice", calories: 350, protein: 18, carbs: 40, fat: 13, servingSize: "1 plate"),
                FoodItem(id: "samosa", name: "Samosa", nameHindi: "समोसा", category: "snacks", calories: 252, protein: 4, carbs: 24, fat: 15, servingSize: "1 piece"),
                FoodItem(id: "chai", name: "Masala Chai", nameHindi: "मसाला चाय", category: "beverages", calories: 75, protein: 2, carbs: 10, fat: 2, servingSize: "1 cup")
            ]
            
            if let category = selectedCategory {
                foods = foods.filter { $0.category == category }
            }
            
            isLoading = false
        }
    }
}

struct CategoryPill: View {
    let name: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption)
                Text(name)
                    .font(.caption.weight(.medium))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(isSelected ? Color.green : Color.gray.opacity(0.15))
            )
            .foregroundStyle(isSelected ? .white : .primary)
        }
        .buttonStyle(.plain)
    }
}

struct FoodItemRow: View {
    let food: FoodItem
    var onAdd: (() -> Void)? = nil
    @State private var quantity = 1
    @State private var isAdding = false

    var body: some View {
        LiquidGlassCard(padding: 12) {
            VStack(spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(food.name)
                            .font(.subheadline.weight(.medium))
                        
                        if let hindi = food.nameHindi {
                            Text(hindi)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        
                        Text(food.servingSize)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(food.calories * quantity)")
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(.orange)
                            .contentTransition(.numericText())
                        Text("kcal")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                
                HStack(spacing: 16) {
                    HStack(spacing: 0) {
                        Button {
                            if quantity > 1 { quantity -= 1 }
                        } label: {
                            Image(systemName: "minus")
                                .font(.caption.weight(.bold))
                                .frame(width: 32, height: 32)
                                .background(Circle().fill(.gray.opacity(0.15)))
                        }
                        
                        Text("\(quantity)")
                            .font(.headline.monospacedDigit())
                            .frame(width: 40)
                            .contentTransition(.numericText())
                        
                        Button {
                            quantity += 1
                        } label: {
                            Image(systemName: "plus")
                                .font(.caption.weight(.bold))
                                .frame(width: 32, height: 32)
                                .background(Circle().fill(.gray.opacity(0.15)))
                        }
                    }
                    .buttonStyle(.plain)
                    
                    Spacer()
                    
                    Button {
                        addToLog()
                    } label: {
                        HStack(spacing: 6) {
                            if isAdding {
                                Image(systemName: "checkmark")
                            } else {
                                Image(systemName: "plus")
                            }
                            Text(isAdding ? "Added" : "Add")
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(isAdding ? AnyShapeStyle(Color.green) : AnyShapeStyle(Color.blue.gradient))
                        )
                    }
                    .buttonStyle(BouncyButton())
                    .disabled(isAdding)
                }
            }
        }
    }
    
    private func addToLog() {
        withAnimation(.spring(response: 0.3)) {
            isAdding = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation {
                isAdding = false
                quantity = 1
            }
            onAdd?()
        }
    }
}

#Preview {
    FoodListView()
}
