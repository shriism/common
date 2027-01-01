import Foundation

/// What sort of knowledge a fact is. Decides how it is taught (see docs/LEARNING.md).
public enum KnowledgeKind: String, Codable, CaseIterable, Sendable {
    case fact, set, place, date, quantity, concept, process, distinction
}

/// One essential thing worth knowing. Scheduling happens per fact, not per card.
public struct Fact: Identifiable, Hashable, Sendable {
    public let id: String
    /// A few words naming the fact without giving it away in full.
    public let title: String
    public let topic: String
    public let subject: String
    public let level: Int
    public let kind: KnowledgeKind
    public let statement: String
    public let detail: String
    public let source: URL?
    public let importance: Int
}

/// Front and back of one flashcard. A fact has several, each asking from another angle.
public struct Flashcard: Identifiable, Hashable, Sendable {
    /// A spot to mark on an unlabelled map.
    public struct Place: Codable, Hashable, Sendable {
        public let latitude: Double
        public let longitude: Double
        public let radiusKm: Double
    }

    public let id: String
    public let factID: String
    public let front: String
    public let back: String
    public let place: Place?

    public init(id: String, factID: String, front: String, back: String, place: Place? = nil) {
        self.id = id; self.factID = factID; self.front = front; self.back = back; self.place = place
    }
}

/// A flashcard dealt into a round.
public struct StudyCard: Hashable, Sendable {
    public let fact: Fact
    public let card: Flashcard
    public let isNew: Bool
    public init(fact: Fact, card: Flashcard, isNew: Bool) {
        self.fact = fact; self.card = card; self.isNew = isNew
    }
}
