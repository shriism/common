import Foundation
import FSRS

/// How well the learner says they recalled a card. Shown as Again, Hard, Good and Easy.
public enum Outcome: String, Codable, CaseIterable, Sendable {
    /// Wrong or couldn't recall.
    case missed
    /// Recalled, but partly or with a struggle.
    case shaky
    case knew
    /// Known cold.
    case instant

    var rating: Rating {
        switch self {
        case .missed: .again
        case .shaky: .hard
        case .knew: .good
        case .instant: .easy
        }
    }

    public var isCorrect: Bool { self != .missed }
}

public struct MemoryState: Codable, Equatable, Sendable {
    public internal(set) var card: Card
    public var due: Date { card.due }
    public var stability: Double { card.stability }
    public var lapses: Int { card.lapses }
    public var reps: Int { card.reps }
}

/// Wraps FSRS-6. Cards missed in a round come back in that round, so the
/// scheduler only plans whole days.
public struct Scheduler: Sendable {
    private let engines: [Int: FSRS]

    public init(fuzz: Bool = true) {
        engines = Dictionary(uniqueKeysWithValues: (1...5).map { level in
            (level, FSRS(parameters: FSRSParameters(
                requestRetention: Self.targetRetention(level: level),
                w: FSRSDefaults.defaultWv6, enableFuzz: fuzz, enableShortTerm: false)))
        })
    }

    /// Core knowledge is held more tightly than obscure topics, so that a very
    /// large collection doesn't bury the learner in reviews.
    public static func targetRetention(level: Int) -> Double {
        level <= 3 ? 0.9 : level == 4 ? 0.87 : 0.82
    }

    private func engine(_ level: Int) -> FSRS { engines[min(max(level, 1), 5)]! }

    public func review(_ state: MemoryState?, outcome: Outcome, level: Int, now: Date) throws -> MemoryState {
        let card = state?.card ?? Card(due: now)
        return MemoryState(card: try engine(level).next(card: card, now: now, grade: outcome.rating).card)
    }

    /// What each rating would do, so that the buttons can show the wait they lead to.
    public func options(_ state: MemoryState?, level: Int, now: Date) throws -> [Outcome: MemoryState] {
        try Dictionary(uniqueKeysWithValues: Outcome.allCases.map { ($0, try review(state, outcome: $0, level: level, now: now)) })
    }

    /// Estimated chance of recalling the fact right now.
    public func recallProbability(_ state: MemoryState, now: Date) -> Double {
        engine(1).getRetrievability(card: state.card, now: now).number
    }
}
