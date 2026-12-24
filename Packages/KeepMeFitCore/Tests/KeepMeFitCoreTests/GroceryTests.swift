import Foundation
import Testing
@testable import KeepMeFitCore

@Suite struct GroceryTests {
    @Test(arguments: [
        ("2 medium onions, finely chopped", "onion"),
        ("1 cup plain yogurt", "yogurt"),
        ("½ cup Greek yogurt (hung curd)", "yogurt"),
        ("200 g paneer, cut into cubes", "paneer"),
        ("4–5 garlic cloves, minced", "garlic"),
        ("2 ½ pounds boneless, skinless chicken thighs, cut into pieces", "chicken thigh"),
        ("1 cup (125 grams) besan ((gram flour))", "besan"),
        ("3 medium tomatoes, pureed", "tomato"),
        ("Juice of 1 whole lemon", "lemon juice"),
        ("Salt, to taste", "salt"),
        ("2 green chillies, slit", "green chilli"),
        ("2 Thai chilies, or to taste", "thai chilli"),
        ("1 cup cilantro leaves", "coriander leaves"),
        ("6 small radishes", "radish"),
        ("1 head broccoli", "broccoli"),
        ("2 heads of lettuce", "lettuce")
    ])
    func ingredientNames(line: String, key: String) {
        #expect(IngredientName.key(for: line) == key)
    }

    @Test func headingsAreNotIngredients() {
        #expect(IngredientName.keys(for: RecipeLine.parse("# Sauce\n1 cup milk")) == ["milk"])
    }

    @Test func subheadingsTypedAsLinesAreSkipped() {
        #expect(IngredientName.key(for: "For the dressing") == nil)
        #expect(IngredientName.key(for: "Ingredients") == nil)
    }

    private let today = Day(number: 1_000)

    @Test func freshThingsExpire() {
        let milk = PantryState(key: "milk", level: .have, bought: [Day(number: 990)])
        #expect(!Reorder.isAtHome(milk, today: today))
        #expect(Reorder.reason(for: milk, today: today) == .pastShelfLife(days: 10))
        let rice = PantryState(key: "rice", level: .have, bought: [Day(number: 900)])
        #expect(Reorder.isAtHome(rice, today: today))
        #expect(Reorder.reason(for: rice, today: today) == nil)
    }

    @Test func learnsHowLongAPurchaseLasts() {
        var rice = PantryState(key: "rice", level: .have,
                               bought: [Day(number: 900), Day(number: 950)],
                               used: [910, 920, 960].map { Day(number: $0) })
        #expect(Reorder.reason(for: rice, today: today) == nil)
        rice.used.append(Day(number: 970))
        #expect(Reorder.reason(for: rice, today: today) == .usuallyUsedUp(meals: 2))
    }

    @Test func shoppingListSkipsStaplesAndWhatIsAtHome() {
        let needs = ShoppingList.needs(
            planned: [("Palak Paneer", ["spinach", "paneer", "salt", "onion"]), ("Poha", ["onion", "poha"])],
            pantry: [PantryState(key: "paneer", level: .have), PantryState(key: "ghee", level: .low)],
            today: today
        )
        #expect(needs.map(\.key) == ["ghee", "onion", "poha", "spinach"])
        #expect(needs[1].recipes == ["Palak Paneer", "Poha"])
        #expect(needs[0].reason == .markedLow)
    }

    @Test func productLinks() throws {
        let link = try #require(ProductLink(sharedText:
            "Check this out https://blinkit.com/prn/amul-taaza-toned-milk/prid/19512"))
        #expect(link.store == .blinkit)
        #expect(link.suggestedName == "Amul Taaza Toned Milk")
        #expect(ProductLink(sharedText: "https://www.swiggy.com/instamart/item/AB12")?.store == .instamart)
        #expect(ProductLink(sharedText: "https://notblinkit.com/x")?.store == .other)
        #expect(ProductLink(sharedText: "no link here") == nil)
    }

    @Test func weekBalanceAveragesOnlyMeasuredMeals() {
        let balance = WeekBalance(meals: [
            (.chicken, 1, Nutrition(calories: 400, protein: 40)),
            (.chicken, 2, Nutrition(calories: 100)),
            (nil, 1, Nutrition())
        ])
        #expect(balance.meals == 3)
        #expect(balance.measuredMeals == 2)
        #expect(balance.averageCalories == 300)
        #expect(balance.averageProtein == 40)
        #expect(balance.proteins == [.chicken: 2])
    }
}

struct RestockTests {
    private func paneer(bought: [Int]) -> PantryState {
        PantryState(key: "paneer", level: .have, bought: bought.map { Day(number: $0) })
    }

    @Test func staleFoodDoesNotLingerOnTheList() {
        #expect(Reorder.reason(for: paneer(bought: [0]), today: Day(number: 40)) == nil)
    }

    @Test func freshFoodIsSuggestedForAWhile() {
        #expect(Reorder.reason(for: paneer(bought: [0, 7]), today: Day(number: 15)) == .pastShelfLife(days: 8))
        #expect(Reorder.reason(for: paneer(bought: [0, 7]), today: Day(number: 60)) == nil)
    }

    @Test func productNamesPointToIngredients() {
        #expect(IngredientName.match(product: "Amul Fresh Paneer 200 g", among: []) == "paneer")
        #expect(IngredientName.match(product: "Dabur Coconut Milk", among: []) == "coconut milk")
        #expect(IngredientName.match(product: "Fortune Chakki Atta", among: ["atta"]) == "atta")
        #expect(IngredientName.match(product: "Epigamia Greek Yogurts", among: []) == "yogurt")
        #expect(IngredientName.match(product: "Surf Excel", among: []) == nil)
    }
}
