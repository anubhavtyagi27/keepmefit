import Foundation
import Testing
@testable import KeepMeFitCore

@Suite struct PlannerTests {
    /// Monday, 4 January 2027.
    private let monday = Day(Date(timeIntervalSince1970: 1_799_064_000), calendar: utc)

    private static let utc: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private func candidate(_ slots: Set<MealSlot> = [.lunch, .dinner], diet: Diet? = .vegetarian,
                           protein: MainProtein = .none, minutes: Int? = nil, servings: Int? = nil,
                           ingredients: Set<String> = [], favorite: Bool = false) -> PlanCandidate {
        PlanCandidate(id: UUID(), tags: RecipeTags(mealSlots: slots, diet: diet, mainProtein: protein),
                      minutes: minutes, servings: servings, ingredientKeys: ingredients, isFavorite: favorite)
    }

    private func weekSlots(_ slots: [MealSlot]) -> [SlotKey] {
        monday.week.flatMap { day in slots.map { SlotKey(day, $0) } }
    }

    @Test func weeksStartOnMonday() {
        #expect(monday.weekday == 2)
        #expect(monday.advanced(by: 3).week.first == monday)
        #expect(monday.advanced(by: 6).week.first == monday)
        #expect(monday.advanced(by: -1).week.last == monday.advanced(by: -1))
        #expect(monday.advanced(by: 5).isWeekend)
    }

    @Test func daysSurviveTimeZones() {
        for zone in ["Asia/Kolkata", "America/Los_Angeles", "Pacific/Auckland"] {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: zone)!
            #expect(Day(monday.date(calendar: calendar), calendar: calendar) == monday)
        }
    }

    @Test func variesRecipesAcrossTheWeek() {
        let library = (0..<10).map { _ in candidate() }
        let plan = Planner(candidates: library, settings: PlannerSettings()).fill(weekSlots([.dinner]))
        #expect(plan.count == 7)
        #expect(Set(plan.map(\.recipeID)).count == 7)
    }

    @Test func avoidsTheSameProteinOnOneDay() {
        let chicken = candidate(protein: .chicken)
        let other = candidate(protein: .chicken)
        let paneer = candidate(protein: .paneer)
        let planner = Planner(candidates: [chicken, other, paneer], settings: PlannerSettings())
        let plan = planner.fill([SlotKey(monday, .lunch), SlotKey(monday, .dinner)])
        #expect(plan.map(\.recipeID).contains(paneer.id))
    }

    @Test func respectsDietAndWeekdayTime() {
        var settings = PlannerSettings()
        settings.diets = [.vegetarian]
        settings.weekdayMinutesLimit = 30
        let meat = candidate(diet: .nonVegetarian)
        let unknown = candidate(diet: nil)
        let slow = candidate(minutes: 60)
        let planner = Planner(candidates: [meat, unknown, slow], settings: settings)
        #expect(planner.ranked(for: SlotKey(monday, .dinner)).isEmpty)
        #expect(planner.ranked(for: SlotKey(monday.advanced(by: 5), .dinner)).map(\.id) == [slow.id])
    }

    @Test func prefersWhatIsAtHomeAndFavourites() {
        let stocked = candidate(ingredients: ["spinach", "paneer"])
        let missing = candidate(ingredients: ["chickpea", "lentil"])
        let planner = Planner(candidates: [missing, stocked], settings: PlannerSettings(),
                              pantry: ["spinach", "paneer"])
        #expect(planner.ranked(for: SlotKey(monday, .dinner)).first?.id == stocked.id)

        let loved = candidate(favorite: true)
        let favourites = Planner(candidates: [candidate(), loved], settings: PlannerSettings())
        #expect(favourites.ranked(for: SlotKey(monday, .dinner)).first?.id == loved.id)
    }

    @Test func bigDinnersCoverTheNextLunch() {
        let big = candidate(servings: 4)
        let planner = Planner(candidates: [big], settings: PlannerSettings())
        let next = SlotKey(monday.advanced(by: 1), .lunch)
        let plan = planner.fill([SlotKey(monday, .dinner), next])
        #expect(plan.last == PlannedMeal(day: next.day, slot: .lunch, recipeID: big.id, isLeftover: true))
    }

    @Test func leavesSlotsEmptyWithNothingSuitable() {
        let planner = Planner(candidates: [candidate([.snack])], settings: PlannerSettings())
        #expect(planner.fill(weekSlots([.breakfast, .dinner])).isEmpty)
    }

    @Test func mealsAreReviewableOnlyOnceOver() {
        #expect(MealSlot.dinner.isOver(on: monday, today: monday.advanced(by: 1), hour: 0))
        #expect(!MealSlot.dinner.isOver(on: monday, today: monday, hour: 20))
        #expect(MealSlot.breakfast.isOver(on: monday, today: monday, hour: 11))
    }
}

struct LeftoverTests {
    @Test func aChosenDinnerLeavesTheNextLunch() {
        let biryani = PlanCandidate(id: UUID(), tags: RecipeTags(mealSlots: [.lunch, .dinner]), servings: 4)
        let other = PlanCandidate(id: UUID(), tags: RecipeTags(mealSlots: [.lunch]))
        let monday = Day(number: 0)
        let planner = Planner(candidates: [biryani, other], settings: PlannerSettings(),
                              context: [PlannedMeal(day: monday, slot: .dinner, recipeID: biryani.id)])
        #expect(planner.fill([SlotKey(monday.advanced(by: 1), .lunch)])
            == [PlannedMeal(day: monday.advanced(by: 1), slot: .lunch, recipeID: biryani.id, isLeftover: true)])
    }
}
