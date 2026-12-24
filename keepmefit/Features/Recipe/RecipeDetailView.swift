import KeepMeFitCore
import SwiftData
import SwiftUI

struct RecipeDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(Cooking.self) private var cooking
    @State private var isCooking = false
    let recipe: RecipeRecord
    @State private var isEditing = false
    @State private var isConfirmingDelete = false
    @State private var isDeleting = false

    var body: some View {
        List {
            if let photo = recipe.coverPhoto {
                RecipePhotoView(data: photo)
                    .frame(height: 240)
                    .clipped()
                    .listRowInsets(EdgeInsets())
            }

            Section {
                if !recipe.summary.isEmpty { Text(recipe.summary) }
                if !recipe.servingsNote.isEmpty {
                    LabeledContent("Yield", value: recipe.servingsNote)
                } else if let servings = recipe.servings {
                    LabeledContent("Serves", value: "\(servings)")
                }
                minutesRow("Prep", recipe.prepMinutes)
                minutesRow("Cook", recipe.cookMinutes)
                minutesRow("Total", recipe.totalMinutes)
                if let url = recipe.videoURL {
                    Link(destination: url) { Label("Watch video", systemImage: "play.rectangle") }
                }
                if let url = recipe.sourceURL {
                    Link(destination: url) { Label(url.host() ?? "Source", systemImage: "link") }
                }
                if !recipe.sourceName.isEmpty {
                    LabeledContent("Source", value: recipe.sourceName)
                }
            }

            lineSection("Ingredients", recipe.ingredients, numbered: false)
            lineSection("Method", recipe.steps, numbered: true)

            if !recipe.notes.isEmpty {
                Section("Notes") { Text(recipe.notes) }
            }

            if !recipe.nutrition.isEmpty {
                Section(recipe.nutritionIsEstimate
                        ? "Nutrition per serving, estimated" : "Nutrition per serving, as published") {
                    nutritionRow("Calories", recipe.calories, unit: "kcal")
                    nutritionRow("Protein", recipe.protein, unit: "g")
                    nutritionRow("Carbs", recipe.carbs, unit: "g")
                    nutritionRow("Fat", recipe.fat, unit: "g")
                    nutritionRow("Fiber", recipe.fiber, unit: "g")
                }
            }

            EstimateSection(recipe: recipe)

            Section {
                Button("Delete recipe", role: .destructive) { isConfirmingDelete = true }
            }
        }
        .navigationTitle(recipe.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button(recipe.isFavorite ? "Remove favourite" : "Favourite",
                   systemImage: recipe.isFavorite ? "heart.fill" : "heart") {
                recipe.isFavorite.toggle()
                recipe.updatedAt = .now
                context.saveNow()
            }
            Button("Edit") { isEditing = true }
        }
        .safeAreaBar(edge: .bottom) {
            let steps = recipe.steps.filter { !$0.isHeading }.map(\.text)
            if !steps.isEmpty {
                Button(cooking.session?.recipeID == recipe.id ? "Continue cooking" : "Start cooking",
                       systemImage: "frying.pan") {
                    cooking.start(recipeID: recipe.id, title: recipe.title, steps: steps)
                    isCooking = true
                }
                .buttonStyle(.glassProminent)
                .controlSize(.large)
                .padding(.bottom, 8)
            }
        }
        .fullScreenCover(isPresented: $isCooking) { CookingView() }
        .sheet(isPresented: $isEditing) {
            RecipeEditorView(recipe: recipe)
        }
        .confirmationDialog("Delete this recipe?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                isDeleting = true
                dismiss()
            }
        }
        // Delete once the screen is gone, so it never reads a removed recipe.
        .onDisappear {
            if isDeleting { RecipeStore(context: context).delete(recipe) }
        }
    }

    @ViewBuilder
    private func minutesRow(_ label: String, _ minutes: Int?) -> some View {
        if let minutes {
            LabeledContent(label, value: Duration.seconds(minutes * 60)
                .formatted(.units(allowed: [.hours, .minutes], width: .abbreviated)))
        }
    }

    @ViewBuilder
    private func nutritionRow(_ label: String, _ value: Double?, unit: String) -> some View {
        if let value {
            LabeledContent(label, value: "\(value.formatted(.number.precision(.fractionLength(0...1)))) \(unit)")
        }
    }

    @ViewBuilder
    private func lineSection(_ title: String, _ lines: [RecipeLine], numbered: Bool) -> some View {
        if !lines.isEmpty {
            Section(title) {
                ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                    if line.isHeading {
                        Text(line.text).font(.headline)
                    } else if numbered {
                        let number = lines.prefix(index + 1).filter { !$0.isHeading }.count
                        Label { Text(line.text) } icon: { Text("\(number)").monospacedDigit() }
                    } else {
                        Text(line.text)
                    }
                }
            }
        }
    }
}
