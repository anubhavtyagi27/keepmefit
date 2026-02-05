import SwiftUI

struct HomeView: View {
    @EnvironmentObject var mealStore: MealStore
    @State private var selectedDate = Date()
    @State private var showMonthPicker = false
    
    private var progress: Double {
        guard mealStore.dailyTarget > 0 else { return 0 }
        return Double(mealStore.todayCalories) / Double(mealStore.dailyTarget)
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    headerSection
                    
                    dateSection
                    
                    progressSection
                        .slideIn(delay: 0.1)
                    
                    macrosSection
                        .slideIn(delay: 0.2)
                    
                    mealsSection
                        .slideIn(delay: 0.3)
                }
                .padding(.horizontal)
                .padding(.bottom, 100)
            }
            .background(
                LinearGradient(
                    colors: [Color.green.opacity(0.1), Color.blue.opacity(0.05)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("keepmefit")
                        .font(.headline)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    StreakBadge(count: mealStore.currentStreak)
                }
            }
        }
        .onChange(of: selectedDate) { oldValue, newValue in
            mealStore.loadMeals(for: newValue)
        }
    }
    
    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(greeting)
                    .font(.title2.bold())
                Text(dateString)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            MonthYearFilterButton(selectedDate: $selectedDate)
        }
        .padding(.top, 8)
    }
    
    private var dateSection: some View {
        RollingDateSelector(selectedDate: $selectedDate)
    }
    
    private var progressSection: some View {
        LiquidGlassCard {
            VStack(spacing: 16) {
                ProgressRing(
                    progress: progress,
                    target: mealStore.dailyTarget,
                    current: mealStore.todayCalories,
                    size: 160
                )
                
                HStack(spacing: 24) {
                    StatItem(value: mealStore.mealsLogged, label: "Meals")
                    StatItem(value: mealStore.caloriesBurned, label: "Burned")
                    StatItem(value: max(0, mealStore.dailyTarget - mealStore.todayCalories), label: "Remaining")
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
    }
    
    private var macrosSection: some View {
        LiquidGlassCard {
            VStack(spacing: 12) {
                HStack {
                    Text("Macros")
                        .font(.headline)
                    Spacer()
                }
                
                MacroProgressBar(
                    label: "Protein",
                    current: mealStore.todayProtein,
                    target: Double(mealStore.proteinTarget),
                    color: .blue
                )

                MacroProgressBar(
                    label: "Carbs",
                    current: mealStore.todayCarbs,
                    target: Double(mealStore.carbsTarget),
                    color: .orange
                )
                
                MacroProgressBar(
                    label: "Fat",
                    current: mealStore.todayFat,
                    target: Double(mealStore.fatTarget),
                    color: .purple
                )
            }
        }
    }
    
    private var mealsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Today's Meals")
                    .font(.headline)
                Spacer()
                Text("\(mealStore.meals.count) items")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            if mealStore.meals.isEmpty {
                LiquidGlassCard {
                    VStack(spacing: 12) {
                        Image(systemName: "fork.knife")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("No meals logged yet")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("Tap + to add your first meal")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                }
            } else {
                ForEach(mealStore.meals) { meal in
                    MealRow(meal: meal)
                        .transition(.asymmetric(
                            insertion: .push(from: .trailing),
                            removal: .push(from: .leading)
                        ))
                }
            }
        }
    }
    
    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        default: return "Good evening"
        }
    }
    
    private var dateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMMM d"
        return formatter.string(from: selectedDate)
    }
}

struct StatItem: View {
    let value: Int
    let label: String
    
    var body: some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.title3.bold().monospacedDigit())
                .contentTransition(.numericText())
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

struct MealRow: View {
    let meal: Meal
    
    private var mealTypeIcon: String {
        switch meal.mealType {
        case "breakfast": return "sunrise.fill"
        case "lunch": return "sun.max.fill"
        case "dinner": return "moon.fill"
        default: return "cup.and.saucer.fill"
        }
    }
    
    private var sourceIcon: String {
        switch meal.source {
        case "photo": return "camera.fill"
        case "voice": return "waveform"
        case "barcode": return "barcode.viewfinder"
        case "text": return "text.alignleft"
        default: return "hand.tap.fill"
        }
    }
    
    var body: some View {
        LiquidGlassCard(padding: 12) {
            HStack(spacing: 12) {
                Image(systemName: mealTypeIcon)
                    .font(.title3)
                    .foregroundStyle(.orange)
                    .frame(width: 36, height: 36)
                    .background(
                        Circle()
                            .fill(.orange.opacity(0.15))
                    )
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(meal.foodName)
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                    
                    HStack(spacing: 8) {
                        Label("\(meal.calories) kcal", systemImage: "flame.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        Image(systemName: sourceIcon)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }
                
                Spacer()
                
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(meal.calories)")
                        .font(.headline.monospacedDigit())
                    Text("kcal")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

#Preview {
    HomeView()
        .environmentObject(MealStore())
}
