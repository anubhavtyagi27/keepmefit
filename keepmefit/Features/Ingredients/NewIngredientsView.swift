import KeepMeFitCore
import SwiftData
import SwiftUI

/// Sorts ingredients the app has not seen: at home, to buy, or a product to keep.
struct NewIngredientsView: View {
    @Environment(\.modelContext) private var context
    let keys: [String]
    let onDone: () -> Void

    @State private var answers: [String: String] = [:]
    @State private var adding: Product?

    private struct Product: Identifiable {
        let id: String
    }

    private var store: GroceryStore { GroceryStore(context: context) }

    var body: some View {
        List {
            Section {
                Button("I have all of these") {
                    keys.filter { answers[$0] == nil }.forEach { store.set($0, to: .have) }
                    onDone()
                }
            } footer: {
                Text("This fills your pantry, so the planner and shopping list know what you have. Skip any you like.")
            }
            ForEach(keys, id: \.self) { key in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(key.capitalized)
                        Spacer()
                        if let answer = answers[key] {
                            Label(answer, systemImage: "checkmark")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    HStack {
                        Button("Have it") {
                            store.set(key, to: .have)
                            answers[key] = "In pantry"
                        }
                        Button("Need to buy") {
                            store.addToList(key)
                            answers[key] = "On the list"
                        }
                        Button("Add product") { adding = Product(id: key) }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        }
        .navigationTitle("New ingredients")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done", action: onDone)
            }
        }
        .sheet(item: $adding) { product in
            AddProductView(ingredient: product.id) { answers[product.id] = "Product saved" }
        }
    }
}
