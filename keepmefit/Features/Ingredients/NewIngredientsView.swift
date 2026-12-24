import KeepMeFitCore
import SwiftData
import SwiftUI

/// Sorts ingredients the app has not seen: at home, to buy, or a product to keep.
struct NewIngredientsView: View {
    @Environment(\.modelContext) private var context
    let keys: [String]
    /// Names the recipe just saved, when nothing else on screen has.
    var savedTitle: String?
    let onDone: () -> Void

    private enum Answer {
        case have, buy, product
    }

    @State private var answers: [String: Answer] = [:]
    @State private var adding: Product?

    private struct Product: Identifiable {
        let id: String
    }

    private var store: GroceryStore { GroceryStore(context: context) }

    /// The chosen answer is filled in, so it reads at a glance.
    @ViewBuilder
    private func choice(_ label: String, _ key: String, _ answer: Answer, action: @escaping () -> Void) -> some View {
        let button = Button {
            action()
            answers[key] = answer
        } label: {
            if answers[key] == answer {
                Label(label, systemImage: "checkmark")
            } else {
                Text(label)
            }
        }
        if answers[key] == answer {
            button.buttonStyle(.borderedProminent)
        } else {
            button.buttonStyle(.bordered)
        }
    }

    var body: some View {
        List {
            if let savedTitle {
                Label("\(savedTitle) is saved in your recipes", systemImage: "checkmark.circle.fill")
            }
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
                        if answers[key] == .product {
                            Label("Product saved", systemImage: "checkmark")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    HStack {
                        choice("Have it", key, .have) {
                            store.set(key, to: .have)
                        }
                        choice("Need to buy", key, .buy) {
                            // Out of stock puts it on the shopping list and nowhere else.
                            store.set(key, to: .out)
                        }
                        Button("Add product") { adding = Product(id: key) }
                            .buttonStyle(.bordered)
                    }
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
            AddProductView(ingredient: product.id) { answers[product.id] = .product }
        }
    }
}
