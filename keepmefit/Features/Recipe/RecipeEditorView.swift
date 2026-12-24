import KeepMeFitCore
import PhotosUI
import SwiftData
import SwiftUI

/// Creates a recipe, or edits one. Changes are applied only on Save.
struct RecipeEditorView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private let recipe: RecipeRecord?
    private let original: RecipeDraft
    @State private var draft: RecipeDraft
    @State private var ingredients: String
    @State private var steps: String
    @State private var videoLink: String
    // Number pads have no return key, so numbers are held as text and read on Save.
    @State private var servings: String
    @State private var prepMinutes: String
    @State private var cookMinutes: String
    @State private var totalMinutes: String
    @State private var sourceLink: String
    @State private var pickedPhoto: PhotosPickerItem?
    @State private var isConfirmingDiscard = false
    @State private var newIngredients: [String] = []
    @State private var isCheckingIngredients = false

    init(recipe: RecipeRecord? = nil) {
        self.recipe = recipe
        let draft = recipe?.draft ?? RecipeDraft(title: "")
        original = draft
        _draft = State(initialValue: draft)
        _ingredients = State(initialValue: RecipeLine.text(from: draft.ingredients))
        _steps = State(initialValue: RecipeLine.text(from: draft.steps))
        _videoLink = State(initialValue: draft.videoURL?.absoluteString ?? "")
        _sourceLink = State(initialValue: draft.sourceURL?.absoluteString ?? "")
        _servings = State(initialValue: draft.servings.map(String.init) ?? "")
        _prepMinutes = State(initialValue: draft.prepMinutes.map(String.init) ?? "")
        _cookMinutes = State(initialValue: draft.cookMinutes.map(String.init) ?? "")
        _totalMinutes = State(initialValue: draft.totalMinutes.map(String.init) ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title", text: $draft.title)
                    TextField("Summary", text: $draft.summary, axis: .vertical)
                    numberField("Servings", text: $servings)
                    numberField("Prep minutes", text: $prepMinutes)
                    numberField("Cook minutes", text: $cookMinutes)
                    numberField("Total minutes", text: $totalMinutes)
                }

                Section("Photo") {
                    if let photo = draft.photos.first {
                        RecipePhotoView(data: photo)
                            .frame(height: 160)
                            .clipped()
                        Button("Remove photo", role: .destructive) { draft.photos.removeFirst() }
                    }
                    PhotosPicker("Choose photo", selection: $pickedPhoto, matching: .images)
                }

                Section {
                    TextField("One per line", text: $ingredients, axis: .vertical)
                        .lineLimit(4...)
                } header: {
                    Text("Ingredients")
                } footer: {
                    Text("Start a line with # to make it a heading.")
                }

                Section("Method") {
                    TextField("One step per line", text: $steps, axis: .vertical)
                        .lineLimit(4...)
                }

                Section {
                    TextField("Video link", text: $videoLink)
                    TextField("Source link", text: $sourceLink)
                } header: {
                    Text("Links")
                } footer: {
                    if !linksAreValid {
                        Text("To save, clear the link or enter a full web address starting with https://")
                            .foregroundStyle(.red)
                    }
                }
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

                Section("Notes") {
                    TextField("Notes", text: $draft.notes, axis: .vertical)
                        .lineLimit(3...)
                }

                Section("Planning tags") {
                    TagFields(tags: $draft.tags)
                }
            }
            .navigationTitle(recipe == nil ? "New recipe" : "Edit recipe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if hasChanges { isConfirmingDiscard = true } else { dismiss() }
                    }
                    .confirmationDialog("Discard your changes?", isPresented: $isConfirmingDiscard,
                                        titleVisibility: .visible) {
                        Button("Discard changes", role: .destructive) { dismiss() }
                        Button("Keep editing", role: .cancel) {}
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(!canSave)
                }
            }
            .onChange(of: pickedPhoto) { loadPhoto() }
            .navigationDestination(isPresented: $isCheckingIngredients) {
                NewIngredientsView(keys: newIngredients) { dismiss() }
                    .navigationBarBackButtonHidden()
            }
            // A swipe would close the sheet without asking.
            .interactiveDismissDisabled(hasChanges)
        }
    }

    private func numberField(_ label: String, text: Binding<String>) -> some View {
        LabeledContent(label) {
            TextField("Not set", text: text)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
        }
    }

    private var canSave: Bool {
        !draft.title.trimmingCharacters(in: .whitespaces).isEmpty && linksAreValid
    }

    /// A link field must be empty or a web address, so a typo is never silently dropped.
    private var linksAreValid: Bool {
        [videoLink, sourceLink].allSatisfy { $0.isEmpty || LinkClassifier.webURL($0) != nil }
    }

    private var hasChanges: Bool {
        draft != original
            || ingredients != RecipeLine.text(from: original.ingredients)
            || steps != RecipeLine.text(from: original.steps)
            || videoLink != original.videoURL?.absoluteString ?? ""
            || sourceLink != original.sourceURL?.absoluteString ?? ""
            || servings != original.servings.map(String.init) ?? ""
            || prepMinutes != original.prepMinutes.map(String.init) ?? ""
            || cookMinutes != original.cookMinutes.map(String.init) ?? ""
            || totalMinutes != original.totalMinutes.map(String.init) ?? ""
    }

    private func loadPhoto() {
        guard let pickedPhoto else { return }
        Task {
            guard let data = try? await pickedPhoto.loadTransferable(type: Data.self) else { return }
            if draft.photos.isEmpty {
                draft.photos = [data]
            } else {
                draft.photos[0] = data
            }
        }
    }

    private func save() {
        draft.title = draft.title.trimmingCharacters(in: .whitespaces)
        draft.ingredients = RecipeLine.parse(ingredients)
        draft.steps = RecipeLine.parse(steps)
        draft.videoURL = LinkClassifier.webURL(videoLink)
        draft.sourceURL = LinkClassifier.webURL(sourceLink)
        draft.servings = Int(servings)
        draft.prepMinutes = Int(prepMinutes)
        draft.cookMinutes = Int(cookMinutes)
        draft.totalMinutes = Int(totalMinutes)
        // A changed serving count makes the imported wording out of date.
        if draft.servings != recipe?.servings { draft.servingsNote = "" }

        let store = RecipeStore(context: context)
        let saved: RecipeRecord
        if let recipe {
            store.update(recipe, with: draft)
            saved = recipe
        } else {
            saved = store.insert(draft)
        }
        // The person has just seen the tags, so complete ones count as confirmed.
        saved.tagsReviewedAt = draft.tags.isComplete ? .now : nil
        context.saveNow()
        // Ask about ingredients the pantry has never heard of, while they are fresh in mind.
        if draft.ingredients != original.ingredients {
            newIngredients = GroceryStore(context: context).unknownIngredients(in: draft.ingredients)
        }
        if newIngredients.isEmpty {
            dismiss()
        } else {
            isCheckingIngredients = true
        }
    }
}
