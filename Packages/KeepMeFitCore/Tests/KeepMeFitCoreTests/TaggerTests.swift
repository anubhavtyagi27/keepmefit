import Testing
@testable import KeepMeFitCore

@Suite struct TaggerTests {
    private func tags(_ title: String, _ ingredients: String = "", categories: [String] = []) -> RecipeTags {
        var recipe = RecipeDraft(title: title)
        recipe.ingredients = RecipeLine.parse(ingredients)
        return RecipeTagger().suggestTags(for: recipe, categories: categories)
    }

    @Test func chickenDish() {
        #expect(tags("Chicken Tikka", "1 cup yogurt")
            == RecipeTags(mealSlots: [.lunch, .dinner], diet: .nonVegetarian, mainProtein: .chicken))
    }

    @Test func titleBeatsIngredientsForProtein() {
        #expect(tags("Palak Paneer", "12 cashews\n200 g paneer\n1 cup milk").mainProtein == .paneer)
    }

    @Test func saucesAndStocksAreNotTheMainProtein() {
        let result = tags("Stir-Fried Bok Choy with Eggs", "3 eggs\n1 tsp oyster sauce\n3 tsp soy sauce")
        #expect(result.mainProtein == .egg)
        #expect(result.diet == .nonVegetarian)
    }

    @Test func wholeWordsOnly() {
        let result = tags("Eggplant Curry", "2 eggplants\n4 graham crackers")
        #expect(result.diet == .vegetarian)
        #expect(result.mainProtein == MainProtein.none)
    }

    @Test func soySauceAloneIsNotSoyProtein() {
        #expect(tags("Noodle Bowl", "2 tbsp soy sauce\n300 g noodles").mainProtein == MainProtein.none)
    }

    @Test func hindiRecipe() {
        let result = tags("चुकंदर एवोकाडो कांजी सलाद", "3 मध्यम चुकंदर\n2 पके एवोकाडो")
        #expect(result.mealSlots == [.lunch, .dinner])
        #expect(result.diet == .vegetarian)
    }

    @Test func titleOnlyRecipeLeavesDietUnknown() {
        let result = tags("Green Pea Soup")
        #expect(result.mealSlots == [.lunch, .dinner])
        #expect(result.diet == nil)
        #expect(result.mainProtein == nil)
        #expect(!result.isComplete)
    }

    @Test func breakfastCategoryWins() {
        #expect(tags("Soya & Green Pea Cutlet", "1 cup soya granules", categories: ["Breakfast"]).mealSlots == [.breakfast])
    }
}
