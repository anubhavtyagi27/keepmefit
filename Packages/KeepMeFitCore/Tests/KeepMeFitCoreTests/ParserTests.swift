import Foundation
import Testing
@testable import KeepMeFitCore

@Suite struct ParserTests {
    @Test(arguments: [("15min", 15), ("1h", 60), ("8h 20min", 500), ("1 hour 5 minutes", 65), ("45", 45)])
    func durations(text: String, minutes: Int) {
        #expect(DurationParser.minutes(from: text) == minutes)
    }

    @Test func unreadableDurations() {
        #expect(DurationParser.minutes(from: nil) == nil)
        #expect(DurationParser.minutes(from: "overnight") == nil)
    }

    @Test(arguments: [("4 to 6 servings", 4), ("Serves 4", 4), ("3-4 servings", 3), ("4 लोगों के लिए", 4)])
    func servings(text: String, expected: Int) {
        #expect(ServingsParser.servings(from: text) == expected)
    }

    @Test(arguments: ["12 eggs", "13 cutlets", "6–8 pancakes", ""])
    func yieldsCountedInPiecesAreNotServings(text: String) {
        #expect(ServingsParser.servings(from: text) == nil)
    }

    @Test func nutritionWithLabelsFirst() {
        let text = "**Calories** 1,413.3 kcals\n**Fat** 18.7 grams\n**Saturated fat** 8.2 grams\n**Protein** 41.8 grams\n**Carbohydrates** 18.1 grams"
        #expect(NutritionParser.nutrition(from: text)
            == Nutrition(calories: 1413.3, protein: 41.8, carbs: 18.1, fat: 18.7))
    }

    @Test func nutritionWithValuesFirst() {
        let text = "37g protein\n11g fiber\n33g carbs\n15g fat\n400 cal"
        #expect(NutritionParser.nutrition(from: text)
            == Nutrition(calories: 400, protein: 37, carbs: 33, fat: 15, fiber: 11))
    }

    @Test func servingSizeLineIsIgnored() {
        #expect(NutritionParser.nutrition(from: "**Serving size** 1 serving").isEmpty)
    }

    @Test func linesAndHeadingsRoundTrip() {
        let lines = RecipeLine.parse("# Marinade\n1 cup curd\n\nFor the dressing:\n salt ")
        #expect(lines == [
            RecipeLine("Marinade", isHeading: true), RecipeLine("1 cup curd"),
            RecipeLine("For the dressing", isHeading: true), RecipeLine("salt")
        ])
        #expect(RecipeLine.parse(RecipeLine.text(from: lines)) == lines)
    }

    @Test func videoLinks() {
        #expect(LinkClassifier.isVideo(URL(string: "https://www.instagram.com/reel/abc/")!))
        #expect(LinkClassifier.isVideo(URL(string: "https://youtu.be/abc")!))
        #expect(!LinkClassifier.isVideo(URL(string: "https://notyoutube.com/abc")!))
        #expect(LinkClassifier.webURL("History Dishtory") == nil)
        #expect(LinkClassifier.webURL("javascript:alert(1)") == nil)
    }
}
