import Foundation

/// Finds a waiting time in a method step, such as "simmer for 15 minutes".
public enum StepTimer {
    public static func minutes(in step: String) -> Int? {
        let text = step.lowercased()
        // For a range such as "8-10 minutes", the shorter time is the moment to check.
        let pattern = /(\d+)(?:\s*(?:-|–|to)\s*\d+)?\s*(minutes?|mins?|hours?|hrs?|मिनट)/
        guard let match = text.firstMatch(of: pattern), let value = Int(match.1), value > 0 else { return nil }
        let minutes = match.2.hasPrefix("h") ? value * 60 : value
        return minutes <= 24 * 60 ? minutes : nil
    }
}
