import KeepMeFitCore
import SwiftData
import SwiftUI

struct PantryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \PantryItem.key) private var items: [PantryItem]
    @State private var newItem = ""

    var body: some View {
        List {
            Section {
                TextField("Add something you have", text: $newItem)
                    .submitLabel(.done)
                    .onSubmit {
                        if let key = GroceryStore.key(for: newItem) {
                            GroceryStore(context: context).set(key, to: .have)
                        }
                        newItem = ""
                    }
            } footer: {
                Text("Rough levels are enough. The planner favours recipes that use what you have.")
            }
            ForEach(items) { item in
                Picker(item.key.capitalized, selection: Binding(
                    get: { item.level },
                    set: { GroceryStore(context: context).set(item.key, to: $0) }
                )) {
                    ForEach(StockLevel.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                }
            }
            .onDelete { offsets in
                offsets.map { items[$0] }.forEach(context.delete)
                context.saveNow()
            }
        }
    }
}
