import Foundation

public struct SessionBuilder: Sendable {
    let content: ContentStore
    let progress: ProgressStore
    /// Map cards need a connection to load imagery.
    let includeMaps: Bool

    public init(content: ContentStore, progress: ProgressStore, includeMaps: Bool = true) {
        self.content = content; self.progress = progress; self.includeMaps = includeMaps
    }

    func flashcards(for factID: String) throws -> [Flashcard] {
        try content.cards(factID: factID).filter { includeMaps || $0.place == nil }
    }

    /// A daily round: reviews first, always leaving room for something new, with
    /// subjects mixed.
    public func daily(size: Int = 12, now: Date) throws -> [StudyCard] {
        let seen = try progress.seenFactIDs()
        let minimumNew = max(1, size / 3)
        let due = try content.facts(ids: progress.dueFactIDs(before: now, limit: size))
        var fresh = try newFacts(count: size, seen: seen)
        let reviews = Array(due.prefix(size - min(minimumNew, fresh.count)))
        fresh = Array(fresh.prefix(size - reviews.count))
        let newIDs = Set(fresh.map(\.id))
        return try cards(Self.spread(reviews + fresh), newIDs: newIDs)
    }

    /// New facts and due reviews from one topic.
    public func topic(_ title: String, now: Date) throws -> [StudyCard] {
        let facts = try content.facts(topic: title)
        let seen = try progress.seenFactIDs()
        return try cards(facts, newIDs: Set(facts.map(\.id)).subtracting(seen))
    }

    /// Unseen facts from one subject.
    public func subject(_ name: String, size: Int = 12) throws -> [StudyCard] {
        let facts = try content.newFacts(subject: name, excluding: progress.seenFactIDs(), limit: size)
        return try cards(facts, newIDs: Set(facts.map(\.id)))
    }

    public func gaps(size: Int = 12) throws -> [StudyCard] {
        try cards(Self.spread(content.facts(ids: progress.gaps(limit: size))), newIDs: [])
    }

    /// Deals one fact per subject in turn, so the largest subject can't crowd out
    /// the rest. Subjects met least go first.
    func newFacts(count: Int, seen: Set<String>) throws -> [Fact] {
        let met = try progress.progressBySubject()
        let subjects = try content.subjects().filter { $0.facts > 0 }
            .sorted { (met[$0.name]?.met ?? 0, $0.name) < (met[$1.name]?.met ?? 0, $1.name) }
        var piles = try subjects.map { try content.newFacts(subject: $0.name, excluding: seen, limit: count) }
        var dealt: [Fact] = []
        while dealt.count < count, piles.contains(where: { !$0.isEmpty }) {
            for i in piles.indices where !piles[i].isEmpty && dealt.count < count {
                dealt.append(piles[i].removeFirst())
            }
        }
        return dealt
    }

    /// Reorders so neighbours differ in subject where possible.
    static func spread(_ facts: [Fact]) -> [Fact] {
        var remaining = facts, result: [Fact] = []
        while !remaining.isEmpty {
            let counts = Dictionary(grouping: remaining, by: \.subject).mapValues(\.count)
            let last = result.last?.subject
            let index = remaining.indices.filter { remaining[$0].subject != last }
                .max { (counts[remaining[$0].subject]!, -$0) < (counts[remaining[$1].subject]!, -$1) } ?? 0
            result.append(remaining.remove(at: index))
        }
        return result
    }

    private func cards(_ facts: [Fact], newIDs: Set<String>) throws -> [StudyCard] {
        try facts.compactMap { fact in
            let isNew = newIDs.contains(fact.id)
            return try card(for: fact, isNew: isNew)
        }
    }

    func card(for fact: Fact, isNew: Bool) throws -> StudyCard? {
        let recent = try progress.recentCardIDs(factID: fact.id)
        return Self.pick(try flashcards(for: fact.id), recent: recent).map { StudyCard(fact: fact, card: $0, isNew: isNew) }
    }

    /// The least recently used card, so learners meet a fact from several angles
    /// instead of memorising one wording. Unused cards go first, in written order.
    static func pick(_ cards: [Flashcard], recent: [String]) -> Flashcard? {
        cards.enumerated().min { a, b in
            let (x, y) = (recent.firstIndex(of: a.element.id) ?? .max, recent.firstIndex(of: b.element.id) ?? .max)
            return x != y ? x > y : a.offset < b.offset
        }?.element
    }
}
