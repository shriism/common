import Foundation

public enum AnswerChecker {
    /// Lowercase, strip accents and punctuation, and drop a leading article.
    public static func normalize(_ text: String) -> String {
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: Locale(identifier: "en_US"))
        let cleaned = folded.replacingOccurrences(of: "&", with: " and ").unicodeScalars.map { scalar -> Character in
            CharacterSet.alphanumerics.contains(scalar) ? Character(scalar) : " "
        }
        var words = String(cleaned).split(separator: " ").map(String.init)
        if words.count > 1, ["the", "a", "an"].contains(words[0]) { words.removeFirst() }
        return words.joined(separator: " ")
    }

    /// Forgives small typos in longer words, but never in numbers or short answers.
    public static func matches(_ response: String, accepted: [String]) -> Bool {
        let given = normalize(response)
        guard !given.isEmpty else { return false }
        return accepted.contains { candidate in
            let target = normalize(candidate)
            if given == target { return true }
            if target.contains(where: \.isNumber) || given.contains(where: \.isNumber) { return false }
            let allowed = target.count >= 9 ? 2 : target.count >= 5 ? 1 : 0
            return allowed > 0 && abs(given.count - target.count) <= allowed && editDistance(given, target) <= allowed
        }
    }

    /// Index of the first list item that `response` names and that isn't already found.
    /// Exact matches win, so a typo-tolerant match can't steal a different item's name.
    public static func matchIndex(_ response: String, in items: [[String]], excluding found: Set<Int>) -> Int? {
        let given = normalize(response)
        let isExact = { (item: [String]) in item.contains { normalize($0) == given } }
        if let exact = items.firstIndex(where: isExact) { return found.contains(exact) ? nil : exact }
        return items.indices.first { !found.contains($0) && matches(response, accepted: items[$0]) }
    }

    public static func parseNumber(_ text: String) -> Double? {
        let trimmed = text.replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespaces)
        guard let value = Double(trimmed), value.isFinite else { return nil }
        return value
    }

    public static func distanceKm(_ lat1: Double, _ lon1: Double, _ lat2: Double, _ lon2: Double) -> Double {
        let rad = Double.pi / 180
        let dLat = (lat2 - lat1) * rad, dLon = (lon2 - lon1) * rad
        let a = pow(sin(dLat / 2), 2) + cos(lat1 * rad) * cos(lat2 * rad) * pow(sin(dLon / 2), 2)
        return 2 * 6371 * asin(min(1, sqrt(a)))
    }

    /// Edit distance where swapping two neighbouring letters counts once.
    static func editDistance(_ lhs: String, _ rhs: String) -> Int {
        let a = Array(lhs), b = Array(rhs)
        if a.isEmpty || b.isEmpty { return max(a.count, b.count) }
        var d = Array(repeating: Array(repeating: 0, count: b.count + 1), count: a.count + 1)
        for i in 0...a.count { d[i][0] = i }
        for j in 0...b.count { d[0][j] = j }
        for i in 1...a.count {
            for j in 1...b.count {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                d[i][j] = min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + cost)
                if i > 1, j > 1, a[i - 1] == b[j - 2], a[i - 2] == b[j - 1] {
                    d[i][j] = min(d[i][j], d[i - 2][j - 2] + 1)
                }
            }
        }
        return d[a.count][b.count]
    }
}
