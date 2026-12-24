import KeepMeFitCore
import SwiftUI

/// Form rows for the tags the planner relies on.
struct TagFields: View {
    @Binding var tags: RecipeTags

    var body: some View {
        ForEach(MealSlot.allCases, id: \.self) { slot in
            Toggle(slot.name, isOn: Binding(
                get: { tags.mealSlots.contains(slot) },
                set: { isOn in
                    if isOn { tags.mealSlots.insert(slot) } else { tags.mealSlots.remove(slot) }
                }
            ))
        }
        Picker("Diet", selection: $tags.diet) {
            Text("Not set").tag(Diet?.none)
            ForEach(Diet.allCases, id: \.self) { diet in
                Text(diet.name).tag(Diet?.some(diet))
            }
        }
        Picker("Main protein", selection: $tags.mainProtein) {
            Text("Not set").tag(MainProtein?.none)
            ForEach(MainProtein.allCases, id: \.self) { protein in
                Text(protein.name).tag(MainProtein?.some(protein))
            }
        }
    }
}
