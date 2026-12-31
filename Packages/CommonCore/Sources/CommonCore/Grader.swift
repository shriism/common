import Foundation

/// Turns answers with several parts into an outcome. Near misses count as shaky.
public enum Grader {
    public static func list(found: Int, of total: Int) -> Outcome {
        if found >= total { return .knew }
        return Double(found) / Double(total) >= 0.6 ? .shaky : .missed
    }

    /// One swapped neighbouring pair is shaky.
    public static func order(_ given: [String], correct: [String]) -> Outcome {
        guard given.count == correct.count else { return .missed }
        let wrong = given.indices.filter { given[$0] != correct[$0] }
        if wrong.isEmpty { return .knew }
        return wrong.count == 2 && wrong[1] == wrong[0] + 1 && correct.count > 3 ? .shaky : .missed
    }

    public static func sort(wrong: Int, of total: Int) -> Outcome {
        wrong == 0 ? .knew : wrong == 1 && total >= 5 ? .shaky : .missed
    }

    public static func number(_ given: Double, value: Double, tolerance: Double) -> Outcome {
        abs(given - value) <= tolerance + 1e-9 ? .knew : .missed
    }

    public static func map(distanceKm: Double, radiusKm: Double) -> Outcome {
        distanceKm <= radiusKm ? .knew : distanceKm <= radiusKm * 1.5 ? .shaky : .missed
    }
}
