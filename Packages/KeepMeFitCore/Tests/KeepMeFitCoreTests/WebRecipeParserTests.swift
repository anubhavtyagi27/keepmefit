import Foundation
import Testing
@testable import KeepMeFitCore

@Suite struct WebRecipeParserTests {
    private let url = URL(string: "https://example.com/recipes/test-curry")!

    @Test func readsStructuredData() {
        let html = """
        <html><head><title>Site</title>
        <script type="application/ld+json">
        {"@graph":[{"@type":"WebPage"},{"@type":["Recipe"],"name":"Test Curry &amp; Rice",
          "recipeYield":["4","4 servings"],"prepTime":"PT15M","totalTime":"PT1H5M",
          "image":[{"url":"https://example.com/a.jpg"}],
          "recipeIngredient":["1 onion","200 g paneer"],
          "recipeInstructions":[{"@type":"HowToSection","name":"Base","itemListElement":[
              {"@type":"HowToStep","text":"Fry the <b>onion</b>."}]},
              {"@type":"HowToStep","text":"Add paneer."}],
          "nutrition":{"calories":"1,200 kcal","proteinContent":"22 g"}}]}
        </script></head></html>
        """
        let recipe = WebRecipeParser.recipe(html: html, url: url)
        #expect(recipe.title == "Test Curry & Rice")
        #expect(recipe.servings == 4)
        #expect(recipe.prepMinutes == 15)
        #expect(recipe.totalMinutes == 65)
        #expect(recipe.ingredients.map(\.text) == ["1 onion", "200 g paneer"])
        #expect(recipe.steps == [RecipeLine("Base", isHeading: true), RecipeLine("Fry the onion ."),
                                 RecipeLine("Add paneer.")])
        #expect(recipe.nutrition == Nutrition(calories: 1200, protein: 22))
        #expect(recipe.sourceURL == url)
        #expect(recipe.tags.mainProtein == .paneer)
        #expect(WebRecipeParser.imageURL(html: html)?.absoluteString == "https://example.com/a.jpg")
    }

    @Test func videoPagesKeepTheLinkAndTitle() {
        let video = URL(string: "https://www.instagram.com/reel/abc/")!
        let recipe = WebRecipeParser.recipe(
            html: #"<meta property="og:title" content="Quick soup">"#, url: video)
        #expect(recipe.title == "Quick soup")
        #expect(recipe.videoURL == video)
        #expect(recipe.sourceURL == nil)
    }

    @Test func emptyPagesStillSaveSomething() {
        #expect(WebRecipeParser.recipe(html: "", url: url).title == "example.com")
    }
}
