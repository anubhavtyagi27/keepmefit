import SwiftUI

@main
struct keepmefitApp: App {
    @StateObject private var authManager = AuthManager()
    @StateObject private var healthManager = HealthKitManager()
    @StateObject private var mealStore = MealStore()
    
    var body: some Scene {
        WindowGroup {
            if authManager.isAuthenticated {
                MainTabView()
                    .environmentObject(authManager)
                    .environmentObject(healthManager)
                    .environmentObject(mealStore)
            } else {
                OnboardingView()
                    .environmentObject(authManager)
            }
        }
    }
}
