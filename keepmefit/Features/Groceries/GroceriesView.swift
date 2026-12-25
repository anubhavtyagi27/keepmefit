import SwiftUI

struct GroceriesView: View {
    enum Page: String, CaseIterable {
        case list = "Shopping", pantry = "Pantry", catalogue = "Catalogue"
    }

    @State private var page = Page.list

    var body: some View {
        NavigationStack {
            Group {
                switch page {
                case .list: ShoppingListView()
                case .pantry: PantryView()
                case .catalogue: CatalogueView()
                }
            }
            .navigationTitle("Groceries")
            .safeAreaInset(edge: .top) {
                Picker("Section", selection: $page) {
                    ForEach(Page.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 8)
            }
        }
    }
}
