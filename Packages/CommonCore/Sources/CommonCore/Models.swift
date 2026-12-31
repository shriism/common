import Foundation

/// What sort of knowledge a fact is. Decides how it is taught (see docs/LEARNING.md).
public enum KnowledgeKind: String, Codable, CaseIterable, Sendable {
    case fact, set, place, date, quantity, concept, process, distinction
}

/// One essential thing worth knowing. Scheduling happens per fact, not per question.
public struct Fact: Identifiable, Hashable, Sendable {
    public let id: String
    public let topic: String
    public let subject: String
    public let level: Int
    public let kind: KnowledgeKind
    public let statement: String
    public let detail: String
    public let source: URL?
    public let importance: Int
}

public struct Question: Identifiable, Hashable, Sendable {
    public let id: String
    public let factID: String
    public let prompt: String
    public let format: Format

    public enum Format: Hashable, Sendable {
        case choice(answer: String, wrong: [String])
        /// Each inner array holds accepted spellings; the first is shown to the learner.
        case type(accepted: [String])
        case list(items: [[String]])
        case order(items: [String])
        case number(value: Double, tolerance: Double, unit: String)
        case map(latitude: Double, longitude: Double, radiusKm: Double)
        case sort(groups: [Group])
        case recall(answer: String)
    }

    public struct Group: Codable, Hashable, Sendable {
        public let name: String
        public let items: [String]
        public init(name: String, items: [String]) { self.name = name; self.items = items }
    }

    public init(id: String, factID: String, prompt: String, format: Format) {
        self.id = id; self.factID = factID; self.prompt = prompt; self.format = format
    }
}

extension Question.Format {
    /// How much the learner must produce unaided: 0 recognise, 1 reconstruct, 2 recall freely.
    public var demand: Int {
        switch self {
        case .choice: 0
        case .sort, .order, .map, .number: 1
        case .type, .list, .recall: 2
        }
    }

    public var name: String {
        switch self {
        case .choice: "choice"
        case .type: "type"
        case .list: "list"
        case .order: "order"
        case .number: "number"
        case .map: "map"
        case .sort: "sort"
        case .recall: "recall"
        }
    }
}

extension Question.Format: Decodable {
    private enum Keys: String, CodingKey {
        case format, answer, wrong, accepted, items, value, tolerance, unit, latitude, longitude, radiusKm, groups
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        let format = try c.decode(String.self, forKey: .format)
        switch format {
        case "choice":
            self = .choice(answer: try c.decode(String.self, forKey: .answer), wrong: try c.decode([String].self, forKey: .wrong))
        case "type": self = .type(accepted: try c.decode([String].self, forKey: .accepted))
        case "list": self = .list(items: try c.decode([[String]].self, forKey: .items))
        case "order": self = .order(items: try c.decode([String].self, forKey: .items))
        case "number":
            self = .number(value: try c.decode(Double.self, forKey: .value),
                           tolerance: try c.decode(Double.self, forKey: .tolerance),
                           unit: try c.decodeIfPresent(String.self, forKey: .unit) ?? "")
        case "map":
            self = .map(latitude: try c.decode(Double.self, forKey: .latitude),
                        longitude: try c.decode(Double.self, forKey: .longitude),
                        radiusKm: try c.decode(Double.self, forKey: .radiusKm))
        case "sort": self = .sort(groups: try c.decode([Question.Group].self, forKey: .groups))
        case "recall": self = .recall(answer: try c.decode(String.self, forKey: .answer))
        default:
            throw DecodingError.dataCorruptedError(forKey: .format, in: c, debugDescription: "Unknown format \(format)")
        }
    }
}

public struct QuizCard: Identifiable, Hashable, Sendable {
    public let fact: Fact
    public let question: Question
    public let isNew: Bool
    public var id: String { question.id }
    public init(fact: Fact, question: Question, isNew: Bool) {
        self.fact = fact; self.question = question; self.isNew = isNew
    }
}
