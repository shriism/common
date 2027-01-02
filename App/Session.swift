import CommonCore
import Foundation
import Observation

/// One round of flashcards.
@MainActor @Observable
final class Session: Identifiable {
    private(set) var queue: [StudyCard]
    private(set) var index = 0
    private(set) var isFlipped = false
    /// Whether the answer has been seen. The card can then be rated from either side.
    private(set) var isRevealed = false
    /// What each rating would do to the schedule. Empty for repeats, which are practice only.
    private(set) var options: [Outcome: MemoryState] = [:]
    private(set) var results: [(fact: Fact, outcome: Outcome)] = []

    @ObservationIgnored private unowned let app: AppModel
    private var attempts: [String: Int] = [:]
    private static let maxAttempts = 4

    init(cards: [StudyCard], app: AppModel) {
        queue = cards
        self.app = app
    }

    var current: StudyCard? { index < queue.count ? queue[index] : nil }
    var isRetry: Bool { current.map { attempts[$0.fact.id, default: 0] > 0 } ?? false }
    var fraction: Double { queue.isEmpty ? 1 : Double(index) / Double(queue.count) }

    func flip() {
        guard let current else { return }
        guard !isRevealed else { return isFlipped.toggle() }
        app.attempt {
            options = isRetry ? [:] : try app.scheduler.options(
                app.progress.memory(factID: current.fact.id), level: current.fact.level, now: .now)
            isFlipped = true
            isRevealed = true
        }
    }

    /// Saves the rating and moves on. Only a card's first rating in a round changes its
    /// schedule. A missed card comes back a few cards later until it's recalled.
    func rate(_ outcome: Outcome) {
        guard let current, isRevealed else { return }
        let fact = current.fact
        app.attempt {
            try app.progress.record(fact: fact, cardID: current.card.id, outcome: outcome, memory: options[outcome], now: .now)
        }
        if !isRetry { results.append((fact, outcome)) }
        attempts[fact.id, default: 0] += 1
        if outcome == .missed, attempts[fact.id]! < Self.maxAttempts {
            queue.insert(StudyCard(fact: fact, card: current.card, isNew: false), at: min(index + 4, queue.count))
        }
        isFlipped = false
        isRevealed = false
        options = [:]
        index += 1
    }

    func close() { app.session = nil }
}
