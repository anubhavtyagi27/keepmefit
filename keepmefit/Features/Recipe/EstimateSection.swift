import KeepMeFitCloud
import KeepMeFitCore
import SwiftData
import SwiftUI

/// Offers to work out nutrition for a recipe that was published without it.
struct EstimateSection: View {
    @Environment(\.modelContext) private var context
    @Environment(CloudSync.self) private var cloud
    let recipe: RecipeRecord
    @State private var isWorking = false
    @State private var message: String?

    var body: some View {
        let ingredients = recipe.ingredients.filter { !$0.isHeading }.map(\.text)
        if cloud.isSignedIn, recipe.nutrition.isEmpty, !ingredients.isEmpty {
            Section {
                Button(isWorking ? "Estimating…" : "Estimate nutrition") {
                    Task { await estimate(ingredients) }
                }
                .disabled(isWorking)
            } footer: {
                Text(message ?? "Sends the title, servings and ingredients to our server and to Anthropic's Claude. The result is a rough estimate, not medical advice.")
            }
        }
    }

    private func estimate(_ ingredients: [String]) async {
        guard let client = cloud.client else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            let estimate = try await client.estimateNutrition(
                title: recipe.title, servings: recipe.servings, ingredients: ingredients)
            recipe.calories = estimate.nutrition.calories
            recipe.protein = estimate.nutrition.protein
            recipe.carbs = estimate.nutrition.carbs
            recipe.fat = estimate.nutrition.fat
            recipe.fiber = estimate.nutrition.fiber
            recipe.servings = recipe.servings ?? estimate.servings
            recipe.nutritionIsEstimate = true
            recipe.updatedAt = .now
            context.saveNow()
        } catch {
            message = CloudClient.serverMessage(error) ?? "Could not get an estimate. Try again later."
        }
    }
}
