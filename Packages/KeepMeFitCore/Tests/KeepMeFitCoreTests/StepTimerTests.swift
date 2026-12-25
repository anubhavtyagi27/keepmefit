import Testing
@testable import KeepMeFitCore

struct StepTimerTests {
    @Test(arguments: [
        ("Simmer for 15 minutes, stirring.", 15),
        ("Cook 8-10 mins until soft", 8),
        ("Soak the rajma for 8 hours.", 480),
        ("Bake 20 to 25 minutes", 20),
        ("5 मिनट पकाएं", 5)
    ])
    func findsTimes(step: String, minutes: Int) {
        #expect(StepTimer.minutes(in: step) == minutes)
    }

    @Test(arguments: ["Add 2 cups of water.", "Cook on high for a whistle.", "Heat to 180 C"])
    func leavesOtherNumbersAlone(step: String) {
        #expect(StepTimer.minutes(in: step) == nil)
    }
}
