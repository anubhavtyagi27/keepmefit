import KeepMeFitCore
import SwiftData
import SwiftUI

/// Preferred brands and packs, each saved from a shop's product link.
struct CatalogueView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \CatalogueItem.key) private var items: [CatalogueItem]
    @State private var isAdding = false

    var body: some View {
        List {
            Button("Add a product link", systemImage: "link.badge.plus") { isAdding = true }
            ForEach(items) { item in
                Link(destination: item.url) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.name)
                        Text([item.key.capitalized, item.packSize, item.store.name]
                            .filter { !$0.isEmpty }.joined(separator: " · "))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(.primary)
                .swipeActions {
                    Button("Delete", role: .destructive) {
                        context.delete(item)
                        context.saveNow()
                    }
                }
            }
        }
        .sheet(isPresented: $isAdding) { AddProductView() }
    }
}

struct AddProductView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var shared: String
    @State private var name: String
    @State private var ingredient = ""
    @State private var packSize = ""

    init(sharedText: String = "") {
        _shared = State(initialValue: sharedText)
        _name = State(initialValue: ProductLink(sharedText: sharedText)?.suggestedName ?? "")
    }

    private var link: ProductLink? { ProductLink(sharedText: shared) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Paste the product link", text: $shared, axis: .vertical)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    PasteButton(payloadType: String.self) { strings in
                        shared = strings.first ?? ""
                    }
                } footer: {
                    if let link {
                        Text(link.store.name)
                    } else if !shared.isEmpty {
                        Text("No web link found in that text.")
                    }
                }
                Section {
                    TextField("Product name, with brand", text: $name)
                    TextField("Ingredient it is, such as milk", text: $ingredient)
                        .textInputAutocapitalization(.never)
                    TextField("Pack size", text: $packSize)
                }
            }
            .navigationTitle("Add product")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .disabled(link == nil || name.trimmingCharacters(in: .whitespaces).isEmpty
                                  || GroceryStore.key(for: ingredient) == nil)
                }
            }
            .onChange(of: shared) {
                if name.isEmpty, let link { name = link.suggestedName }
            }
        }
    }

    private func save() {
        guard let link, let key = GroceryStore.key(for: ingredient) else { return }
        context.insert(CatalogueItem(key: key, name: name.trimmingCharacters(in: .whitespaces),
                                     packSize: packSize, link: link))
        context.saveNow()
        dismiss()
    }
}
