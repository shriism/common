import Foundation

public struct SessionBuilder: Sendable {
    let content: ContentStore
    let progress: ProgressStore
    /// Map questions need a connection to load imagery.
    let includeMaps: Bool

    public init(content: ContentStore, progress: ProgressStore, includeMaps: Bool = true) {
        self.content = content; self.progress = progress; self.includeMaps = includeMaps
    }

    func questions(for factID: String) throws -> [Question] {
        try content.questions(factID: factID).filter { includeMaps || $0.format.name != "map" }
    }

    /// A daily round: reviews first, always leaving room for something new, with
    /// subjects mixed.
    public func daily(size: Int = 12, now: Date) throws -> [QuizCard] {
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
    public func topic(_ title: String, now: Date) throws -> [QuizCard] {
        let facts = try content.facts(topic: title)
        let seen = try progress.seenFactIDs()
        return try cards(facts, newIDs: Set(facts.map(\.id)).subtracting(seen))
    }

    /// Unseen facts from one subject.
    public func subject(_ name: String, size: Int = 12) throws -> [QuizCard] {
        let facts = try content.newFacts(subject: name, excluding: progress.seenFactIDs(), limit: size)
        return try cards(facts, newIDs: Set(facts.map(\.id)))
    }

    public func gaps(size: Int = 12) throws -> [QuizCard] {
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

    private func cards(_ facts: [Fact], newIDs: Set<String>) throws -> [QuizCard] {
        try facts.compactMap { fact in
            let isNew = newIDs.contains(fact.id)
            return try card(for: fact, isNew: isNew)
        }
    }

    /// Another go at a fact that was just missed, using a different question if there is one.
    public func retry(_ card: QuizCard) throws -> QuizCard {
        let others = try questions(for: card.fact.id).filter { $0.id != card.question.id }
        let next = others.min { $0.format.demand < $1.format.demand } ?? card.question
        return QuizCard(fact: card.fact, question: next, isNew: false)
    }

    func card(for fact: Fact, isNew: Bool) throws -> QuizCard? {
        let questions = try questions(for: fact.id)
        let state = try progress.memory(factID: fact.id)
        let recent = try progress.recentQuestionIDs(factID: fact.id)
        return Self.pick(questions, stability: state?.stability, recent: recent)
            .map { QuizCard(fact: fact, question: $0, isNew: isNew) }
    }

    /// Recognition first, then harder recall as the memory gets stronger. Within the
    /// right difficulty, the least recently used question wins, so learners meet a
    /// fact from several angles instead of memorising one card.
    static func pick(_ questions: [Question], stability: Double?, recent: [String]) -> Question? {
        let target = switch stability {
        case nil: 0
        case .some(..<4): 1
        default: 2
        }
        func staleness(_ q: Question) -> Int { recent.firstIndex(of: q.id) ?? Int.max }
        return questions.enumerated().min { a, b in
            let (da, db) = (abs(a.element.format.demand - target), abs(b.element.format.demand - target))
            if da != db { return da < db }
            let (sa, sb) = (staleness(a.element), staleness(b.element))
            return sa != sb ? sa > sb : a.offset < b.offset
        }?.element
    }
}
